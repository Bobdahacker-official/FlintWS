#include "slots.h"
#include "stm32h7xx.h"

uint32_t crc32(const void *data,uint32_t size) {
    const uint8_t *p=data;
    uint32_t x=~0u;
    while (size--) {
        x^=*p++;
        for (int j=0;j<8;j++) x=(x>>1)^((x&1)?0xedb88320u:0);
    }
    return ~x;
}

bool valid(uint32_t base) {
    const Record *r=record(base);
    const uint32_t *v=(const uint32_t *)base;
    return r->magic==MAGIC && r->base==base && r->size>=512 && r->size<=MAX_APP &&
        r->generation==~r->inverse && v[0]==0x20020000u && (v[1]&1) &&
        v[1]>=base && v[1]<base+r->size && crc32(v,r->size)==r->crc;
}

// Each slot occupies sector 1 of its physical bank. The loader in sector 0
// has no erase or write entry point. A record is published only after readback.
static bool change(uint32_t addr,const uint32_t *data) {
    bool second=addr>=B_BASE;
    uint32_t offset=addr-(second?B_BASE:A_BASE);
    if (offset>=SLOT_BYTES || (offset&31) || (!data && offset)) return false;
    volatile uint32_t *sr=second?&FLASH->SR2:&FLASH->SR1;
    volatile uint32_t *cr=second?&FLASH->CR2:&FLASH->CR1;
    volatile uint32_t *ccr=second?&FLASH->CCR2:&FLASH->CCR1;
    volatile uint32_t *key=second?&FLASH->KEYR2:&FLASH->KEYR1;
    if (*sr & (FLASH_SR_QW|FLASH_SR_BSY)) return false;
    if (*cr & FLASH_CR_LOCK) {
        *key=0x45670123; *key=0xcdef89ab;
        if (*cr & FLASH_CR_LOCK) return false;
    }
    const uint32_t errors=FLASH_SR_WRPERR|FLASH_SR_PGSERR|FLASH_SR_STRBERR|
        FLASH_SR_INCERR|FLASH_SR_OPERR|FLASH_SR_DBECCERR;
    *ccr=errors|FLASH_SR_EOP;
    if (data) {
        uint32_t mask=__get_PRIMASK();
        __disable_irq();
        *cr=FLASH_CR_PG|FLASH_CR_PSIZE_1;
        __DSB();
        for (unsigned i=0;i<8;i++) ((volatile uint32_t *)addr)[i]=data[i];
        __DSB();
        __set_PRIMASK(mask);
    } else {
        *cr=FLASH_CR_SER|FLASH_CR_PSIZE_1|(1u<<FLASH_CR_SNB_Pos);
        *cr|=FLASH_CR_START;
    }
    while (*sr & (FLASH_SR_QW|FLASH_SR_BSY)) {}
    *cr=FLASH_CR_LOCK;
    __DSB(); __ISB();
    if (*sr & errors) return false;
    if (data) for (unsigned i=0;i<8;i++) if (((volatile uint32_t *)addr)[i]!=data[i]) return false;
    return true;
}
bool erase_slot(uint32_t base) { return change(base,0); }
bool program_word(uint32_t addr,const uint32_t data[8]) { return change(addr,data); }
bool mark(uint32_t base,bool confirmed) {
    const uint32_t word[8]={confirmed?ACCEPT:ATTEMPT};
    return change(base+MAX_APP+(confirmed?64:32),word);
}
