#include <stdbool.h>
#include <stdint.h>
#include <string.h>
#include "stm32h7xx.h"
#include "FreeRTOS.h"
#include "task.h"
#include "queue.h"
#include "tusb.h"
#include "service.h"

#define BIT(n) (1UL << (n))
#define LINK_ENABLE BIT(7)
#define LED_A BIT(4)
#define LED_B BIT(5)
#define LINE_SIZE 256
static QueueHandle_t incoming;
static volatile bool lost_data;
static volatile bool radio_enabled;

void _init(void) {}
void fatal(void) {
    __disable_irq();
    GPIOC->BSRR = LINK_ENABLE << 16;
    GPIOD->BSRR = LED_A | LED_B;
    for (;;) __WFI();
}
void vApplicationMallocFailedHook(void) { fatal(); }
void vApplicationStackOverflowHook(TaskHandle_t task, char *name) {
    (void)task;
    (void)name;
    fatal();
}

static void mode(GPIO_TypeDef *gpio, unsigned pin, unsigned mode) {
    MODIFY_REG(gpio->MODER, 3UL << (pin * 2), mode << (pin * 2));
}
static void alternate(unsigned pin, unsigned af) {
    unsigned shift = (pin % 8) * 4;
    MODIFY_REG(GPIOA->AFR[pin / 8], 15UL << shift, af << shift);
    GPIOA->OSPEEDR |= 3UL << (pin * 2);
    mode(GPIOA, pin, 2);
}

static void hardware_init(void) {
    RCC->AHB4ENR |= RCC_AHB4ENR_GPIOAEN | RCC_AHB4ENR_GPIOCEN | RCC_AHB4ENR_GPIODEN;
    RCC->AHB4ENR |= RCC_AHB4ENR_GPIOBEN | RCC_AHB4ENR_GPIOEEN;
    (void)RCC->AHB4ENR;
    GPIOE->BSRR = (1u<<15)|(1u<<8)|(1u<<7);
    GPIOE->OTYPER |= BIT(7)|BIT(8);
    mode(GPIOE,15,1);
    mode(GPIOE,14,0);
    mode(GPIOE,7,1);
    mode(GPIOE,8,1);
    // PB14/15 route to the second connector on the HS controller's internal FS PHY.
    MODIFY_REG(GPIOB->AFR[1],0xff000000u,0xcc000000u);
    GPIOB->OSPEEDR |= 15u<<28;
    mode(GPIOB,14,2);
    mode(GPIOB,15,2);
    GPIOD->BSRR = (LED_A | LED_B | BIT(10)) << 16;
    GPIOC->BSRR = (LINK_ENABLE | BIT(6)) << 16;
    mode(GPIOD, 4, 1);
    mode(GPIOD, 5, 1);
    mode(GPIOD, 10, 1); // RS-485 receive
    mode(GPIOC, 6, 1);  // J2 host power off
    mode(GPIOC, 7, 1);
    mode(GPIOA, 0, 0);  // USER, external pull-up

    // HSI64 runs the CPU and APB2. PLL1Q uses the independent 25 MHz HSE.
    RCC->CR |= RCC_CR_HSEON;
    for (unsigned timeout = 8000000; !(RCC->CR & RCC_CR_HSERDY); --timeout)
        if (!timeout) fatal();
    RCC->PLLCKSELR = RCC_PLLCKSELR_PLLSRC_HSE | (5UL << RCC_PLLCKSELR_DIVM1_Pos);
    RCC->PLLCFGR = RCC_PLLCFGR_PLL1RGE_2 | RCC_PLLCFGR_DIVQ1EN;
    RCC->PLL1DIVR = 95 | (3UL << RCC_PLL1DIVR_P1_Pos) |
                    (9UL << RCC_PLL1DIVR_Q1_Pos) | (3UL << RCC_PLL1DIVR_R1_Pos);
    RCC->CR |= RCC_CR_PLL1ON;
    for (unsigned timeout = 8000000; !(RCC->CR & RCC_CR_PLL1RDY); --timeout)
        if (!timeout) fatal();
    MODIFY_REG(RCC->D2CCIP2R, RCC_D2CCIP2R_USBSEL, RCC_D2CCIP2R_USBSEL_0);
    PWR->CR3 |= PWR_CR3_USB33DEN;
    RCC->AHB1ENR |= RCC_AHB1ENR_USB2OTGFSEN | RCC_AHB1ENR_USB1OTGHSEN;
    RCC->APB2ENR |= RCC_APB2ENR_USART1EN;
    (void)RCC->APB2ENR;
    alternate(11, 10);
    alternate(12, 10);
    USB_OTG_FS->GCCFG &= ~USB_OTG_GCCFG_VBDEN;
    USB_OTG_FS->GOTGCTL |= USB_OTG_GOTGCTL_BVALOEN | USB_OTG_GOTGCTL_BVALOVAL;
    USB_OTG_HS->GCCFG &= ~USB_OTG_GCCFG_VBDEN;
    NVIC_SetPriority(OTG_HS_IRQn, 6);
    NVIC_SetPriority(OTG_FS_IRQn, 6);
    NVIC_SetPriority(USART1_IRQn, 7);
}

void OTG_FS_IRQHandler(void) { tud_int_handler(0); }

void USART1_IRQHandler(void) {
    BaseType_t wake = pdFALSE;
    uint32_t errors = USART_ISR_ORE | USART_ISR_NE | USART_ISR_FE;
    if (USART1->ISR & errors) {
        lost_data = true;
        USART1->ICR = USART_ICR_ORECF | USART_ICR_NECF | USART_ICR_FECF;
    }
    while (USART1->ISR & USART_ISR_RXNE_RXFNE) {
        uint8_t c = USART1->RDR;
        if (xQueueSendFromISR(incoming, &c, &wake) != pdPASS) lost_data = true;
    }
    portYIELD_FROM_ISR(wake);
}

static void radio_power_link(bool enable) {
    GPIOC->BSRR = LINK_ENABLE << 16;
    NVIC_DisableIRQ(USART1_IRQn);
    USART1->CR1 = 0;
    xQueueReset(incoming);
    lost_data = false;
    radio_enabled = enable;
    if (!enable) {
        mode(GPIOA, 9, 3);
        mode(GPIOA, 10, 3);
        return;
    }
    alternate(9, 7);
    alternate(10, 7);
    MODIFY_REG(GPIOA->PUPDR, 3UL << 20, 1UL << 20);
    USART1->BRR = (configCPU_CLOCK_HZ + 57600) / 115200;
    USART1->ICR = USART_ICR_ORECF | USART_ICR_NECF | USART_ICR_FECF;
    USART1->CR1 = USART_CR1_RE | USART_CR1_TE | USART_CR1_RXNEIE_RXFNEIE | USART_CR1_UE;
    NVIC_EnableIRQ(USART1_IRQn);
    GPIOC->BSRR = LINK_ENABLE;
}

static void usb_task(void *arg) {
    (void)arg;
    tusb_rhport_init_t init = {.role = TUSB_ROLE_DEVICE, .speed = TUSB_SPEED_FULL};
    configASSERT(tusb_init(0, &init));
    usb_alive=true;
    for (;;) tud_task();
}

static void write_console(const char *data, size_t size) {
    TickType_t start = xTaskGetTickCount();
    while (size && tud_cdc_connected()) {
        size_t sent = tud_cdc_write(data, size);
        tud_cdc_write_flush();
        data += sent;
        size -= sent;
        if (xTaskGetTickCount() - start > pdMS_TO_TICKS(250)) break;
        if (!sent) vTaskDelay(1);
    }
}
void say(const char *message) { write_console(message, strlen(message)); }

static void command(char *line) {
    if (shutting_down || local_command(line)) return;
    if (!strcmp(line, "help")) {
        say("help | version | link on/off | scan | join [\"SSID\",\"password\"] | status | leave\r\n"
            "id | clock [YYYYMMDDhhmmss] | storage | setup | slot | poweroff | dns hostname | ble on/off | ble send text | ble read\r\n");
    } else if (!strcmp(line, "version")) {
        say("Quantz M1 Rev F / FreeRTOS " tskKERNEL_VERSION_NUMBER " / USB1 console\r\n");
    } else if (!strcmp(line, "link on") || !strcmp(line, "link off")) {
        radio_power_link(!strcmp(line, "link on"));
        say(radio_enabled ? "UART enabled\r\n" : "UART isolated\r\n");
    } else if (!radio_enabled) {
        say("UART isolated. Use link on.\r\n");
    } else {
        // The caller supplies one line and reserves room for the final newline.
        size_t count = strlen(line);
        line[count++] = '\n';
        for (size_t i = 0; i < count; i++) {
            TickType_t start = xTaskGetTickCount();
            while (!(USART1->ISR & USART_ISR_TXE_TXFNF)) {
                if (xTaskGetTickCount() - start > pdMS_TO_TICKS(50)) {
                    say("UART timeout\r\n");
                    return;
                }
            }
            USART1->TDR = (uint8_t)line[i];
        }
    }
}

static void console_task(void *arg) {
    (void)arg;
    char input[LINE_SIZE];
    size_t used = 0;
    bool overflow = false, opened = false;
    radio_power_link((GPIOA->IDR & BIT(0)) != 0);
    for (;;) {
        console_alive=true;
        bool connected = tud_cdc_connected();
        if (connected != opened) {
            opened = connected;
            used = 0;
            overflow = false;
            memset(input, 0, sizeof input);
            if (opened) {
                say("Quantz M1 Rev F / FreeRTOS / type help\r\n");
                say(radio_enabled ? "UART enabled\r\n" : "USER recovery / UART isolated\r\n");
            }
        }
        while (connected && tud_cdc_available()) {
            int c = tud_cdc_read_char();
            if (c < 0) break;
            if (c == '\r' || c == '\n') {
                input[used] = 0;
                if (overflow) say("Invalid or oversized line\r\n");
                else if (used) command(input);
                memset(input, 0, sizeof input);
                used = 0;
                overflow = false;
            } else if (c == 8 || c == 127) {
                if (used) used--;
            } else if (c < 32 || used >= LINE_SIZE - 1) {
                overflow = true;
            } else {
                input[used++] = (char)c;
            }
        }
        char data[128];
        size_t count = 0;
        while (count < sizeof data && xQueueReceive(incoming, data + count, 0) == pdPASS) count++;
        if (connected && count) write_console(data, count);
        if (lost_data) {
            lost_data = false;
            say("\r\nUART overrun. Retry command.\r\n");
        }
        vTaskDelay(pdMS_TO_TICKS(2));
    }
}

static void heartbeat(void *arg) {
    (void)arg;
    for (;;) {
        GPIOD->BSRR = LED_A | (radio_enabled ? LED_B : LED_B << 16);
        vTaskDelay(pdMS_TO_TICKS(60));
        GPIOD->BSRR = LED_A << 16;
        vTaskDelay(pdMS_TO_TICKS(940));
    }
}

int main(void) {
    hardware_init();
    incoming = xQueueCreate(4096, 1);
    configASSERT(incoming);
    configASSERT(xTaskCreate(usb_task, "usb", 1024, NULL, 5, NULL) == pdPASS);
    configASSERT(xTaskCreate(console_task, "console", 1024, NULL, 3, NULL) == pdPASS);
    configASSERT(xTaskCreate(heartbeat, "heartbeat", 256, NULL, 1, NULL) == pdPASS);
    configASSERT(xTaskCreate(drive_task,"storage",1024,NULL,4,NULL)==pdPASS);
    configASSERT(xTaskCreate(system_task,"system",1024,NULL,2,NULL)==pdPASS);
    vTaskStartScheduler();
    fatal();
}
