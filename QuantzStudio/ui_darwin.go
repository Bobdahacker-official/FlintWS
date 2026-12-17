package main

import (
	"github.com/ebitengine/purego"
	"github.com/ebitengine/purego/objc"
	"runtime"
	"structs"
)

func init() { runtime.LockOSThread() }

type point struct {
	_    structs.HostLayout
	X, Y float64
}
type rect struct {
	_            structs.HostLayout
	Origin, Size point
}

func window(url string) {
	for _, lib := range []string{"Cocoa", "WebKit"} {
		if _, e := purego.Dlopen("/System/Library/Frameworks/"+lib+".framework/"+lib, purego.RTLD_GLOBAL|purego.RTLD_LAZY); e != nil {
			panic(e)
		}
	}
	sel := objc.RegisterName
	class := func(name string) objc.ID { return objc.ID(objc.GetClass(name)) }
	newObj := func(name string) objc.ID { return class(name).Send(sel("new")) }
	str := func(s string) objc.ID { return class("NSString").Send(sel("stringWithUTF8String:"), s) }
	pool := newObj("NSAutoreleasePool")
	defer pool.Send(sel("drain"))
	app := class("NSApplication").Send(sel("sharedApplication"))
	app.Send(sel("setActivationPolicy:"), 0)
	delegate, e := objc.RegisterClass("QuantzWindowHandler", objc.GetClass("NSObject"), nil, nil, []objc.MethodDef{
		{Cmd: sel("applicationShouldTerminateAfterLastWindowClosed:"), Fn: func(self objc.ID, cmd objc.SEL, sender objc.ID) bool { return true }},
	})
	if e != nil {
		panic(e)
	}
	app.Send(sel("setDelegate:"), objc.ID(delegate).Send(sel("new")))
	bar := newObj("NSMenu")
	menu := func(title string) objc.ID {
		item := newObj("NSMenuItem")
		bar.Send(sel("addItem:"), item)
		sub := class("NSMenu").Send(sel("alloc")).Send(sel("initWithTitle:"), str(title))
		item.Send(sel("setSubmenu:"), sub)
		return sub
	}
	add := func(m objc.ID, title, action, key string) {
		m.Send(sel("addItemWithTitle:action:keyEquivalent:"), str(title), sel(action), str(key))
	}
	main := menu(service)
	add(main, "Quit Quantz Studio", "terminate:", "q")
	edit := menu("Edit")
	for _, t := range [][3]string{{"Undo", "undo:", "z"}, {"Cut", "cut:", "x"}, {"Copy", "copy:", "c"}, {"Paste", "paste:", "v"}, {"Select All", "selectAll:", "a"}} {
		add(edit, t[0], t[1], t[2])
	}
	app.Send(sel("setMainMenu:"), bar)
	size := rect{Size: point{X: 1280, Y: 780}}
	w := class("NSWindow").Send(sel("alloc")).Send(sel("initWithContentRect:styleMask:backing:defer:"), size, 15, 2, false)
	w.Send(sel("setTitle:"), str(service))
	w.Send(sel("setContentMinSize:"), point{X: 820, Y: 580})
	view := class("WKWebView").Send(sel("alloc")).Send(sel("initWithFrame:configuration:"), size, newObj("WKWebViewConfiguration"))
	view.Send(sel("setAutoresizingMask:"), 18)
	w.Send(sel("setContentView:"), view)
	link := class("NSURL").Send(sel("URLWithString:"), str(url))
	request := class("NSURLRequest").Send(sel("requestWithURL:"), link)
	view.Send(sel("loadRequest:"), request)
	w.Send(sel("center"))
	w.Send(sel("makeKeyAndOrderFront:"), objc.ID(0))
	app.Send(sel("activateIgnoringOtherApps:"), true)
	app.Send(sel("run"))
}
