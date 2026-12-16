import board
import digitalio
import storage
import usb_cdc

# Short D7 to GND during MCU reset to expose CIRCUITPY for service.
with digitalio.DigitalInOut(board.D7) as service:
    service.switch_to_input(pull=digitalio.Pull.UP)
    if service.value:
        storage.disable_usb_drive()
usb_cdc.enable(console=False, data=True)
