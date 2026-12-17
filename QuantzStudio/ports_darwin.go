package main

import (
	"os/exec"
	"regexp"
	"strings"
)

// Match the USB serial interface ancestry rather than probing arbitrary modems.
func usbPorts() []string {
	data, e := exec.Command("/usr/sbin/ioreg", "-r", "-c", "IOUSBHostDevice", "-l", "-w", "0").Output()
	list := []string{}
	if e != nil {
		return list
	}
	modem := regexp.MustCompile(`"IOCalloutDevice" = "(/dev/cu\.[^"]+)"`)
	usb := regexp.MustCompile(`(?m)^([ |]*)\+-o .+<class (?:IOUSBHostDevice|AppleUSBDevice|AppleUSBHostDevice),.*$`)
	blocks := usb.FindAllStringIndex(string(data), -1)
	for i, b := range blocks {
		end := len(data)
		if i+1 < len(blocks) {
			end = blocks[i+1][0]
		}
		chunk := string(data[b[0]:end])
		if strings.Contains(chunk, `"idVendor" = 51966`) && strings.Contains(chunk, `"idProduct" = 16385`) {
			for _, m := range modem.FindAllStringSubmatch(chunk, -1) {
				list = append(list, m[1])
			}
		}
	}
	return list
}
