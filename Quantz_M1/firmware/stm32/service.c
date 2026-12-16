#include "stm32h7xx.h"
#include "FreeRTOS.h"
#include "task.h"
#include "slots.h"
#include "service.h"
#include <string.h>
#include <stdio.h>
#include <stdlib.h>

volatile bool shutting_down, console_alive, usb_alive;
static volatile bool confirmed, updating;
static bool shutdown_requested;
static uint32_t target,length,expected,written;
static TickType_t last;
#define KEY (1u<<14)
#define SDA (1u<<8)
#define SCL (1u<<7)

// DS3231MZ. PE7 and PE8 are open drain with external pull-ups.
static void level(unsigned mask,bool high) {
    GPIOE->BSRR=high?mask:mask<<16;
    for (volatile int i=0;i<75;i++) __NOP();
}
static bool send_byte(uint8_t data) {
    for (int i=7;i>=0;i--) {
        level(SDA,data&(1u<<i));
        level(SCL,true); level(SCL,false);
    }
    level(SDA,true); level(SCL,true);
    bool ack=!(GPIOE->IDR&SDA);
    level(SCL,false);
    return ack;
}
static void stop(void) {
    level(SDA,false); level(SCL,true); level(SDA,true);
}
static bool rtc(uint8_t reg,uint8_t *data,int n,bool write) {
    level(SDA,true); level(SCL,true); level(SDA,false); level(SCL,false);
    bool ok=send_byte(0xd0) && send_byte(reg);
    if (write) {
        while (ok && n--) ok=send_byte(*data++);
    } else if (ok) {
        level(SDA,true); level(SCL,true); level(SDA,false); level(SCL,false);
        ok=send_byte(0xd1);
        while (ok && n--) {
            level(SDA,true);
            uint8_t v=0;
            for (int i=0;i<8;i++) {
                level(SCL,true);
                v=(v<<1)|!!(GPIOE->IDR&SDA);
                level(SCL,false);
            }
            *data++=v;
            level(SDA,!n); level(SCL,true); level(SCL,false);
        }
    }
    stop();
    return ok;
}
static int decimal(uint8_t b) { return (b>>4)*10+(b&15); }
static uint8_t bcd(int n) { return (n/10)*16+n%10; }
static bool set_clock(const char *s) {
    if (strlen(s)!=14 || strspn(s,"0123456789")!=14 || strncmp(s,"20",2)) return false;
    int v[6];
    for (int i=0;i<6;i++) v[i]=10*(s[2*i+2]-'0')+s[2*i+3]-'0';
    int y=v[0],m=v[1],d=v[2];
    int days[]={31,28+(y%4==0),31,30,31,30,31,31,30,31,30,31};
    if (m<1 || m>12 || d<1 || d>days[m-1] || v[3]>23 || v[4]>59 || v[5]>59) return false;
    int dow=6+y*365+(y+3)/4+d-1;
    for (int i=0;i<m-1;i++) dow+=days[i];
    uint8_t time[]={bcd(v[5]),bcd(v[4]),bcd(v[3]),(dow%7)+1,bcd(d),bcd(m),bcd(y)};
    uint8_t control=4,status=0;
    return rtc(14,&control,1,true) && rtc(0,time,7,true) && rtc(15,&status,1,true);
}
static void show_clock(void) {
    uint8_t t[7],status;
    char buf[64];
    if (!rtc(0,t,7,false) || !rtc(15,&status,1,false)) say("RTC missing\r\n");
    else if (status&128) say("RTC needs UTC time\r\n");
    else {
        snprintf(buf,sizeof buf,"UTC 20%02d%02d%02d%02d%02d%02d\r\n",
                 decimal(t[6]),decimal(t[5]),decimal(t[4]),decimal(t[2]),decimal(t[1]),decimal(t[0]));
        say(buf);
    }
}
static int hex(char c) {
    if (c>='0' && c<='9') return c-'0';
    if (c>='a' && c<='f') return c-'a'+10;
    return -1;
}
static void cancel(void) {
    updating=false;
    drive_unlock();
    say("UPDATE ABORTED\r\n");
}
static void begin(const char *s) {
    char *end;
    uint32_t base=strtoul(s,&end,16);
    if (*end!=' ' || base!=(SCB->VTOR==A_BASE?B_BASE:A_BASE)) goto reject;
    length=strtoul(end+1,&end,10);
    if (*end!=' ' || length<512 || length>MAX_APP) goto reject;
    expected=strtoul(end+1,&end,16);
    if (*end || (GPIOA->IDR&1) || !confirmed || shutdown_requested || !drive_lock()) goto reject;
    target=base;
    written=0;
    updating=true;
    if (!erase_slot(base)) { cancel(); return; }
    last=xTaskGetTickCount();
    say("READY\r\n");
    return;
reject:
    say("REJECTED\r\n");
}
static void receive(const char *s) {
    last=xTaskGetTickCount();
    if (!strcmp(s,"commit") && written==length && crc32((void *)target,length)==expected) {
        const uint32_t *v=(const uint32_t *)target;
        if (v[0]!=0x20020000 || !(v[1]&1) || v[1]<target || v[1]>=target+length) {cancel();return;}
        uint32_t gen=record(SCB->VTOR)->generation+1;
        uint32_t header[8]={MAGIC,target,length,expected,gen,~gen};
        if (!program_word(target+MAX_APP,header) || !valid(target)) {cancel();return;}
        say("REBOOT\r\n");
        vTaskDelay(pdMS_TO_TICKS(150));
        NVIC_SystemReset();
    }
    if (strncmp(s,"data ",5) || written>=length) {cancel();return;}
    uint32_t words[8];
    memset(words,0xff,sizeof words);
    uint32_t n=length-written;
    if (n>32) n=32;
    if (strlen(s+5)!=2*n) {cancel();return;}
    for (unsigned i=0;i<n;i++) {
        int h=hex(s[5+i*2]),l=hex(s[6+i*2]);
        if (h<0 || l<0) {cancel();return;}
        ((uint8_t *)words)[i]=(h<<4)|l;
    }
    if (!program_word(target+written,words)) {cancel();return;}
    written+=n;
    say("OK\r\n");
}
bool local_command(char *line) {
    char buf[88];
    if (updating) receive(line);
    else if (!strcmp(line,"id")) {
        volatile uint32_t *u=(volatile uint32_t *)UID_BASE;
        snprintf(buf,sizeof buf,"QMF-%08lX%08lX%08lX\r\n",u[0],u[1],u[2]);
        say(buf);
    } else if (!strcmp(line,"clock")) show_clock();
    else if (!strncmp(line,"clock ",6)) {
        if (set_clock(line+6)) show_clock(); else say("Invalid UTC or RTC unavailable\r\n");
    } else if (!strcmp(line,"storage")) {
        snprintf(buf,sizeof buf,"NAND %lu sectors of 512 bytes\r\n",drive_size());
        say(buf);
    } else if (!strcmp(line,"slot")) {
        snprintf(buf,sizeof buf,"SLOT %08lx %lu %s\r\n",SCB->VTOR,record(SCB->VTOR)->generation,
                 confirmed?"OK":"TRIAL");
        say(buf);
    } else if (!strncmp(line,"update ",7)) begin(line+7);
    else if (!strcmp(line,"poweroff")) shutdown_requested=true;
    else return false;
    return true;
}

void system_task(void *arg) {
    (void)arg;
    unsigned held=0;
    bool armed=false;
    TickType_t start=xTaskGetTickCount();
    confirmed=record(SCB->VTOR)->confirmed[0]==ACCEPT;
    for (;;) {
        TickType_t now=xTaskGetTickCount();
        if (!confirmed && now-start>pdMS_TO_TICKS(3000) && usb_alive && console_alive && drive_alive && drive_size()) {
            if (!mark(SCB->VTOR,true)) NVIC_SystemReset();
            confirmed=true;
        }
        if (confirmed) IWDG1->KR=0xaaaa;
        if (updating && now-last>pdMS_TO_TICKS(15000)) cancel();
        if (GPIOE->IDR&KEY) {armed=true;held=0;}
        else if (armed && ++held>=75) {armed=false;shutdown_requested=true;}
        if (shutdown_requested && !updating) {
            shutdown_requested=false;
            if (!drive_lock()) say("Eject USB2 storage first, then retry\r\n");
            else {
                shutting_down=true;
                say("Powering down\r\n");
                vTaskDelay(pdMS_TO_TICKS(300));
                GPIOC->BSRR=1u<<23;
                GPIOE->BSRR=1u<<31;
                while (true) { IWDG1->KR=0xaaaa; vTaskDelay(20); }
            }
        }
        vTaskDelay(pdMS_TO_TICKS(20));
    }
}
