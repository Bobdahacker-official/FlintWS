package main

import (
	"fmt"
	"os"
	"os/exec"
	"os/signal"
	"runtime"
	"syscall"
)

func init() { runtime.LockOSThread() }

// Linux opens Quantz Studio in the user's desktop browser while the same
// loopback-only local service handles the UI, projects and board sessions.
func window(url string) {
	for _, opener := range [][]string{{"xdg-open", url}, {"gio", "open", url}} {
		if _, err := exec.LookPath(opener[0]); err != nil {
			continue
		}
		if err := exec.Command(opener[0], opener[1:]...).Start(); err == nil {
			fmt.Println("Quantz Studio is open in your browser.")
			c := make(chan os.Signal, 1)
			signal.Notify(c, os.Interrupt, syscall.SIGTERM)
			<-c
			return
		}
	}
	fmt.Fprintln(os.Stderr, "Could not open a browser. Open this address manually:", url)
	c := make(chan os.Signal, 1)
	signal.Notify(c, os.Interrupt, syscall.SIGTERM)
	<-c
}
