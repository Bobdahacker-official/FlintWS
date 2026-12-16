#include "slots.h"
#include "stm32h7xx.h"
static void reset(void) { NVIC_SystemReset(); }
void Reset_Handler(void);
__attribute__((section(".isr_vector"),used))
const uintptr_t vectors[16]={0x20020000,(uintptr_t)Reset_Handler,[2 ... 15]=(uintptr_t)reset};
void Reset_Handler(void) {
    // Latch power before the operator releases SW4, including on watchdog restart.
    RCC->AHB4ENR|=RCC_AHB4ENR_GPIOEEN;
    (void)RCC->AHB4ENR;
    GPIOE->BSRR=1u<<15;
    MODIFY_REG(GPIOE->MODER,3u<<30,1u<<30);
    bool a=valid(A_BASE), b=valid(B_BASE);
    uint32_t base=select_slot(record(A_BASE),a,record(B_BASE),b);
    if (!base) {
        GPIOE->BSRR=1u<<31;
        for (;;) __WFI();
    }
    if (record(base)->confirmed[0]!=ACCEPT) {
        if (!mark(base,false)) reset();
        // ~8 seconds at nominal LSI. The application must explicitly confirm.
        IWDG1->KR=0xcccc;
        IWDG1->KR=0x5555;
        IWDG1->PR=6;
        IWDG1->RLR=1023;
        while (IWDG1->SR) {}
        IWDG1->KR=0xaaaa;
    }
    SCB->VTOR=base;
    __DSB(); __ISB();
    __asm volatile ("msr msp,%0\n bx %1"::"r"(*(uint32_t *)base),"r"(*(uint32_t *)(base+4)):"memory");
    __builtin_unreachable();
}
