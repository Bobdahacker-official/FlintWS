//go:build !darwin

package main

import (
	"go.bug.st/serial/enumerator"
	"strings"
)

func usbPorts() []string {
	list := []string{}
	ports, _ := enumerator.GetDetailedPortsList()
	for _, p := range ports {
		if strings.EqualFold(p.VID, "cafe") && p.PID == "4001" {
			list = append(list, p.Name)
		}
	}
	return list
}
