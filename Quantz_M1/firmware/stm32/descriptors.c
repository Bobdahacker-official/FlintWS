#include "stm32h7xx.h"
#include "tusb.h"

// TinyUSB's development VID and single-CDC example PID.
static const tusb_desc_device_t device = {
    .bLength = sizeof(tusb_desc_device_t), .bDescriptorType = TUSB_DESC_DEVICE,
    .bcdUSB = 0x0200,
#ifdef SECOND_PORT
    .bMaxPacketSize0 = 64, .idVendor = 0xcafe, .idProduct = 0x4002,
#else
    .bDeviceClass = TUSB_CLASS_MISC,
    .bDeviceSubClass = MISC_SUBCLASS_COMMON, .bDeviceProtocol = MISC_PROTOCOL_IAD,
    .bMaxPacketSize0 = 64, .idVendor = 0xcafe, .idProduct = 0x4001,
#endif
    .bcdDevice = 0x0100, .iManufacturer = 1, .iProduct = 2, .iSerialNumber = 3,
    .bNumConfigurations = 1
};
static const uint8_t configuration[] = {
#ifdef SECOND_PORT
    TUD_CONFIG_DESCRIPTOR(1, 1, 0, TUD_CONFIG_DESC_LEN + TUD_MSC_DESC_LEN, TUSB_DESC_CONFIG_ATT_SELF_POWERED, 2),
    TUD_MSC_DESCRIPTOR(0, 4, 0x01, 0x81, 64)
#else
    TUD_CONFIG_DESCRIPTOR(1, 2, 0, TUD_CONFIG_DESC_LEN + TUD_CDC_DESC_LEN, 0, 500),
    TUD_CDC_DESCRIPTOR(0, 4, 0x81, 8, 0x02, 0x82, 64)
#endif
};

const uint8_t *tud_descriptor_device_cb(void) { return (const uint8_t *)&device; }
const uint8_t *tud_descriptor_configuration_cb(uint8_t index) {
    return index == 0 ? configuration : NULL;
}

const uint16_t *tud_descriptor_string_cb(uint8_t index, uint16_t langid) {
    (void)langid;
    static uint16_t result[33];
#ifdef SECOND_PORT
    static const char *const names[] = {"","Quantz","M1 Internal NAND","","Storage"};
#else
    static const char *const names[] = {"", "Quantz", "M1 Rev F", "", "FreeRTOS console"};
#endif
    unsigned count = 0;
    if (index == 0) {
        result[++count] = 0x409;
    } else if (index == 3) {
        const volatile uint32_t *uid = (const volatile uint32_t *)UID_BASE;
        for (unsigned i = 0; i < 3; i++) {
            uint32_t word = uid[i];
            for (int shift = 28; shift >= 0; shift -= 4)
                result[++count] = "0123456789ABCDEF"[(word >> shift) & 15];
        }
    } else if (index < sizeof names / sizeof names[0]) {
        const char *name = names[index];
        while (*name && count < 32) result[++count] = *name++;
    } else {
        return NULL;
    }
    result[0] = (TUSB_DESC_STRING << 8) | (2 * count + 2);
    return result;
}
