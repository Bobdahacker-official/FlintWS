#pragma once
#include <stdbool.h>
#include <stdint.h>
void say(const char *);
void drive_task(void *);
bool drive_lock(void);
void drive_unlock(void);
uint32_t drive_size(void);
void system_task(void *);
bool local_command(char *);
extern volatile bool shutting_down;
extern volatile bool console_alive, usb_alive, drive_alive;
