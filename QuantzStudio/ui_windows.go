package main

import (
	"github.com/jchv/go-webview2"
	"os/exec"
	"runtime"
)

func init() { runtime.LockOSThread() }
func window(url string) {
	w := webview2.NewWithOptions(webview2.WebViewOptions{AutoFocus: true, WindowOptions: webview2.WindowOptions{Title: service, Width: 1340, Height: 860, Center: true}})
	if w == nil {
		exec.Command("rundll32", "url.dll,FileProtocolHandler", url).Start()
		select {}
	}
	defer w.Destroy()
	w.SetSize(820, 580, webview2.HintMin)
	w.Navigate(url)
	w.Run()
}
