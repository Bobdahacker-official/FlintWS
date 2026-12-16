DEPS ?= deps
PREFIX ?= arm-none-eabi-
RT = $(DEPS)/freertos
PORT = $(RT)/portable/GCC/ARM_CM7/r0p1
USB = $(DEPS)/tinyusb/src
DWC = $(USB)/portable/synopsys/dwc2
H7 = $(DEPS)/h7/Source/Templates
TARGET = images/quantz-e
FLAGS = -mcpu=cortex-m7 -mthumb -mfpu=fpv5-d16 -mfloat-abi=hard -Os -ffunction-sections -fdata-sections
FLAGS += -DSTM32H743xx -DUSE_PWR_LDO_SUPPLY -DUSER_VECT_TAB_ADDRESS -Istm32 -I$(RT)/include -I$(PORT)
FLAGS += -I$(DEPS)/cmsis/CMSIS/Core/Include -I$(DEPS)/h7/Include -I$(USB)
SRC = stm32/main.c stm32/descriptors.c $(H7)/gcc/startup_stm32h743xx.s $(H7)/system_stm32h7xx.c
SRC += $(RT)/tasks.c $(RT)/queue.c $(RT)/list.c $(RT)/portable/MemMang/heap_4.c $(PORT)/port.c
SRC += $(USB)/tusb.c $(USB)/common/tusb_fifo.c $(USB)/device/usbd.c $(USB)/device/usbd_control.c
SRC += $(USB)/class/cdc/cdc_device.c $(DWC)/dcd_dwc2.c $(DWC)/dwc2_common.c

.PHONY: all
all: $(TARGET).bin $(TARGET).hex

build/quantz.elf: $(SRC) $(wildcard stm32/*.h) stm32/flash.ld Makefile
	mkdir -p build images
	$(PREFIX)gcc $(FLAGS) $(CPPFLAGS) -Wall -Wextra -Werror=implicit-function-declaration $(SRC) \
	    -nostartfiles -Tstm32/flash.ld -Wl,--gc-sections,-Map,build/quantz.map $(LDFLAGS) \
	    -Wl,--start-group -lc -lm -lgcc -lnosys -Wl,--end-group -o $@
	$(PREFIX)size $@

$(TARGET).bin: build/quantz.elf
	$(PREFIX)objcopy -O binary $< $@

$(TARGET).hex: build/quantz.elf
	$(PREFIX)objcopy -O ihex $< $@
