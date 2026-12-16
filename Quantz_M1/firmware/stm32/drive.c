// Second, independently linked TinyUSB instance. All media traffic runs in its task.
#include "stm32h7xx.h"
#include "FreeRTOS.h"
#include "task.h"
#include "tusb.h"
#include <string.h>

#define CS0 (1u<<13)
#define CS1 (1u<<12)
#define CLOCK (1u<<11)
#define MOSI (1u<<10)
#define MISO (1u<<9)
volatile bool drive_alive;
static bool slow = true;
static volatile bool ejected, busy, frozen, online;
static uint32_t count[2];
static inline void half_cycle(void) {
    if (slow) for (volatile unsigned i=0;i<30;i++) __NOP();
}
static uint8_t transfer(uint8_t value) {
    unsigned in=0;
    for (int bit=7;bit>=0;--bit) {
        GPIOE->BSRR = value & (1u<<bit) ? MOSI : MOSI<<16;
        half_cycle();
        GPIOE->BSRR = CLOCK;
        half_cycle();
        in = (in<<1) | !!(GPIOE->IDR & MISO);
        GPIOE->BSRR = CLOCK<<16;
    }
    return in;
}
static void release_bus(void) {
    GPIOE->BSRR = CS0|CS1;
    transfer(255);
}
static bool wait_byte(uint8_t expected, unsigned ms) {
    TickType_t start=xTaskGetTickCount();
    do {
        if (transfer(255)==expected) return true;
    } while (xTaskGetTickCount()-start < pdMS_TO_TICKS(ms));
    return false;
}
static uint8_t command(unsigned chip, uint8_t op, uint32_t arg) {
    release_bus();
    GPIOE->BSRR=(chip ? CS1:CS0)<<16;
    if (!wait_byte(255,500)) return 255;
    transfer(0x40|op);
    for (int i=24;i>=0;i-=8) transfer(arg>>i);
    transfer(op==0 ? 0x95 : op==8 ? 0x87 : 1);
    for (int i=0;i<16;i++) {
        uint8_t r=transfer(255);
        if (!(r&128)) return r;
    }
    return 255;
}
static uint16_t crc16(const uint8_t *p, unsigned size) {
    uint16_t crc=0;
    while (size--) {
        crc ^= (uint16_t)*p++ << 8;
        for (int i=0;i<8;i++) crc=(crc<<1)^((crc&0x8000)?0x1021:0);
    }
    return crc;
}
static bool data_in(uint8_t *p, unsigned size) {
    if (!wait_byte(0xfe,300)) return false;
    for (unsigned i=0;i<size;i++) p[i]=transfer(255);
    uint16_t crc=(uint16_t)transfer(255)<<8;
    crc |= transfer(255);
    return crc==crc16(p,size);
}
static uint32_t init_chip(unsigned chip) {
    // SDHC only. Verify R7, OCR, CSD version, capacity and CRC.
    if (command(chip,0,0)!=1 || command(chip,8,0x1aa)!=1) return 0;
    transfer(255); transfer(255);
    if (transfer(255)!=1 || transfer(255)!=0xaa) return 0;
    TickType_t start=xTaskGetTickCount();
    for (;;) {
        if (command(chip,55,0)>1) return 0;
        uint8_t r=command(chip,41,1u<<30);
        if (!r) break;
        if (r!=1 || xTaskGetTickCount()-start>pdMS_TO_TICKS(2000)) return 0;
        vTaskDelay(pdMS_TO_TICKS(5));
    }
    if (command(chip,58,0) || (transfer(255)&0xc0)!=0xc0) return 0;
    transfer(255); transfer(255); transfer(255);
    uint8_t csd[16];
    if (command(chip,9,0) || !data_in(csd,16) || (csd[0]>>6)!=1) return 0;
    uint32_t csize=((csd[7]&63)<<16)|(csd[8]<<8)|csd[9];
    return (csize+1)*1024;
}
static bool block(unsigned lba, uint8_t *buf, bool write) {
    unsigned chip=lba>=count[0];
    if (chip) lba-=count[0];
    if (lba>=count[chip] || command(chip,write?24:17,lba)) return false;
    if (!write) return data_in(buf,512);
    transfer(255); transfer(0xfe);
    for (int i=0;i<512;i++) transfer(buf[i]);
    uint16_t crc=crc16(buf,512);
    transfer(crc>>8); transfer(crc);
    if ((transfer(255)&31)!=5 || !wait_byte(255,1500)) return false;
    return command(chip,13,0)==0 && transfer(255)==0;
}
static int32_t io(uint32_t lba,uint32_t offset,void *buf,uint32_t size,bool write) {
    if (offset || size!=512 || !online || frozen || ejected) return -1;
    busy=true;
    bool ok=block(lba,buf,write);
    release_bus();
    busy=false;
    if (!ok) tud_msc_set_sense(0,SCSI_SENSE_MEDIUM_ERROR,write?0x0c:0x11,0);
    return ok ? 512 : -1;
}
int32_t tud_msc_read10_cb(uint8_t lun,uint32_t lba,uint32_t off,void *buf,uint32_t len) {
    (void)lun; return io(lba,off,buf,len,false);
}
int32_t tud_msc_write10_cb(uint8_t lun,uint32_t lba,uint32_t off,uint8_t *buf,uint32_t len) {
    (void)lun; return io(lba,off,buf,len,true);
}
void tud_msc_inquiry_cb(uint8_t lun,uint8_t vendor[8],uint8_t product[16],uint8_t rev[4]) {
    (void)lun;
    memcpy(vendor,"QUANTZ  ",8); memcpy(product,"M1 Internal NAND",16); memcpy(rev,"F001",4);
}
bool tud_msc_test_unit_ready_cb(uint8_t lun) {
    if (online && !ejected && !frozen) return true;
    tud_msc_set_sense(lun,SCSI_SENSE_NOT_READY,0x3a,0);
    return false;
}
void tud_msc_capacity_cb(uint8_t lun,uint32_t *blocks,uint16_t *size) {
    (void)lun; *blocks=online ? count[0]+count[1]:0; *size=512;
}
bool tud_msc_start_stop_cb(uint8_t lun,uint8_t state,bool start,bool eject) {
    (void)lun; (void)state;
    if (eject) ejected=!start;
    return !busy;
}
int32_t tud_msc_scsi_cb(uint8_t lun,uint8_t const cmd[16],void *buf,uint16_t len) {
    (void)buf; (void)len;
    if (cmd[0]==0x35 && !busy) return 0; // synchronous writes, no volatile cache
    tud_msc_set_sense(lun,SCSI_SENSE_ILLEGAL_REQUEST,0x20,0);
    return -1;
}
void tud_mount_cb(void) { ejected=false; }
void OTG_HS_IRQHandler(void) { tud_int_handler(1); }
bool drive_lock(void) {
    taskENTER_CRITICAL();
    if (!busy && (!online || ejected || !tud_mounted())) frozen=true;
    bool result=frozen;
    taskEXIT_CRITICAL();
    return result;
}
void drive_unlock(void) { frozen=false; }
uint32_t drive_size(void) { return online ? count[0]+count[1]:0; }
void drive_task(void *arg) {
    (void)arg;
    GPIOE->BSRR=CS0|CS1|MOSI|(CLOCK<<16);
    MODIFY_REG(GPIOE->MODER,0x3ffu<<18,0x154u<<18);
    vTaskDelay(pdMS_TO_TICKS(20));
    for (int i=0;i<16;i++) transfer(255);
    for (int i=0;i<2;i++) {
        count[i]=init_chip(i);
        release_bus();
    }
    slow=false;
    online=count[0]>=7812500 && count[1]>=7812500 && count[0]<33554432 && count[1]<33554432;
    tusb_rhport_init_t init={.role=TUSB_ROLE_DEVICE,.speed=TUSB_SPEED_FULL};
    configASSERT(tusb_init(1,&init));
    drive_alive=true;
    for (;;) tud_task();
}
