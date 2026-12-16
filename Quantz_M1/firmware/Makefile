DEPS ?= deps
PREFIX ?= arm-none-eabi-
RT = $(DEPS)/freertos
PORT = $(RT)/portable/GCC/ARM_CM7/r0p1
USB = $(DEPS)/tinyusb/src
DWC = $(USB)/portable/synopsys/dwc2
H7 = $(DEPS)/h7/Source/Templates
TARGET = images/quantz-f
FLAGS = -mcpu=cortex-m7 -mthumb -mfpu=fpv5-d16 -mfloat-abi=hard -Os -ffunction-sections -fdata-sections
FLAGS += -DSTM32H743xx -DUSE_PWR_LDO_SUPPLY  -Istm32 -I$(RT)/include -I$(PORT)
FLAGS += -I$(DEPS)/cmsis/CMSIS/Core/Include -I$(DEPS)/h7/Include -I$(USB)
COMMON = $(USB)/tusb.c $(USB)/common/tusb_fifo.c $(USB)/device/usbd.c $(USB)/device/usbd_control.c \
    $(DWC)/dcd_dwc2.c $(DWC)/dwc2_common.c stm32/descriptors.c
MSC = $(COMMON) $(USB)/class/msc/msc_device.c stm32/drive.c
SRC = stm32/main.c stm32/service.c stm32/slots.c $(H7)/gcc/startup_stm32h743xx.s $(H7)/system_stm32h7xx.c \
    $(RT)/tasks.c $(RT)/queue.c $(RT)/list.c $(RT)/portable/MemMang/heap_4.c $(PORT)/port.c \
    $(COMMON) $(USB)/class/cdc/cdc_device.c
CFLAGS = $(FLAGS) $(CPPFLAGS) -Wall -Wextra -Werror=implicit-function-declaration
LD = -nostartfiles -Tstm32/flash.ld -Wl,--gc-sections $(LDFLAGS)
LIBS = -Wl,--start-group -lc -lm -lgcc -lnosys -Wl,--end-group
HEADERS = $(wildcard stm32/*.h) stm32/flash.ld Makefile

.PHONY: all
all: $(TARGET).bin $(TARGET).hex images/slot-b.bin

build images:
	mkdir -p $@

# TinyUSB keeps a single static device context. Link two disjoint copies,
# renaming only the second stack's own definitions, never RTOS or libc imports.
build/msc.o: $(MSC) $(HEADERS) | build
	$(PREFIX)gcc $(CFLAGS) -DSECOND_PORT -nostdlib -r $(MSC) -o build/usb2.o
	$(PREFIX)nm -g --defined-only build/usb2.o | awk '$$3 ~ /^(tu|dfifo|dcd|usbd|msc|dwc2|_tu|_usbd)/ { print $$3, "port2_"$$3 }' >build/namespace
	$(PREFIX)objcopy --redefine-syms=build/namespace build/usb2.o $@

build/slot-a.elf: BASE=0x08020000
build/slot-b.elf: BASE=0x08120000
build/slot-%.elf: $(SRC) build/msc.o $(HEADERS)
	$(PREFIX)gcc $(CFLAGS) $(SRC) build/msc.o $(LD) -Wl,--defsym=IMAGE_BASE=$(BASE),-Map,$@.map $(LIBS) -o $@
	$(PREFIX)size $@

build/boot.elf: stm32/boot.c stm32/slots.c $(HEADERS) | build
	$(PREFIX)gcc $(CFLAGS) stm32/boot.c stm32/slots.c $(LD) -Wl,--defsym=IMAGE_BASE=0x08000000 $(LIBS) -o $@

images/%.bin: build/%.elf | images
	$(PREFIX)objcopy -O binary $< $@

$(TARGET).bin: images/boot.bin images/slot-a.bin factory_image.py
	python3 factory_image.py

$(TARGET).hex: $(TARGET).bin
	$(PREFIX)objcopy -I binary -O ihex --change-addresses 0x08000000 $< $@
.SECONDARY:
