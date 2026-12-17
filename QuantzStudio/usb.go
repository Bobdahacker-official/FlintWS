package main

import (
	"bufio"
	"encoding/json"
	"errors"
	"fmt"
	"go.bug.st/serial"
	"regexp"
	"strings"
	"time"
)

var m1ID = regexp.MustCompile(`^QM[DEF]-[0-9A-Fa-f]{24}$`)

type console struct {
	port   serial.Port
	reader *bufio.Reader
}

func openUSB(path string) (*console, error) {
	p, e := serial.Open(path, &serial.Mode{BaudRate: 115200, DataBits: 8, StopBits: serial.OneStopBit})
	if e != nil {
		return nil, e
	}
	if e = p.SetReadTimeout(350 * time.Millisecond); e != nil {
		p.Close()
		return nil, e
	}
	p.SetDTR(true)
	return &console{p, bufio.NewReaderSize(p, 2048)}, nil
}
func (c *console) ask(cmd string) (string, error) {
	c.port.ResetInputBuffer()
	if _, e := c.port.Write([]byte(cmd + "\n")); e != nil {
		return "", e
	}
	until := time.Now().Add(2300 * time.Millisecond)
	for time.Now().Before(until) {
		line, e := c.reader.ReadString('\n')
		if e != nil {
			return "", e
		}
		line = strings.TrimSpace(line)
		if line == "" || strings.HasPrefix(line, "Quantz M1 Rev ") && strings.Contains(line, "type help") {
			continue
		}
		if cmd == "id" && !m1ID.MatchString(line) {
			continue
		}
		return line, nil
	}
	return "", errors.New("No matching Quantz M1 reply. Check J1 and close other serial monitors")
}
func (d *device) sampleUSB() (M, error) {
	c, e := openUSB(d.Address)
	if e != nil {
		return nil, e
	}
	defer c.port.Close()
	id, e := c.ask("id")
	if e != nil {
		return nil, e
	}
	if d.ID != "" && d.ID != id {
		return nil, errors.New("Different board at this USB port")
	}
	data := M{"serial": id, "model": "M1"}
	if s, e := c.ask("storage"); e == nil {
		var sectors uint64
		if _, e = fmt.Sscanf(s, "NAND %d sectors", &sectors); e == nil {
			data["bytes"] = sectors * 512
		}
	}
	if s, e := c.ask("clock"); e == nil {
		data["clock"] = s
	}
	if s, e := c.ask("status"); e == nil {
		var r M
		if json.Unmarshal([]byte(s), &r) == nil && r != nil {
			data["radio"] = r
		} else {
			data["message"] = s
		}
	}
	return data, nil
}
