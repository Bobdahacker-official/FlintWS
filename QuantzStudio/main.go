package main

import (
	"crypto/rand"
	"crypto/subtle"
	"embed"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"github.com/zalando/go-keyring"
	"io/fs"
	"net"
	"net/http"
	"os"
	"path/filepath"
	"regexp"
	"slices"
	"strings"
	"sync"
	"time"
	"unicode/utf8"
)

//go:embed web/*
var files embed.FS

type M = map[string]any

const service = "Quantz Studio"

type board struct {
	ID, Name, Model, Address, Pin string
	Remember                      bool
}
type device struct {
	board
	io      sync.Mutex
	token   string
	http    *http.Client
	Metrics M
	Last    int64
	Error   string
}
type config struct {
	Farm     bool
	Interval int
	Boards   []board
}
type studio struct {
	sync.Mutex
	edit           sync.Mutex
	path, projects string
	devices        map[string]*device
	farm           bool
	interval       int
	usb, lan       []string
	scanning       bool
	workers        chan struct{}
}

func newStudio(path, projects string) *studio {
	s := &studio{path: path, projects: projects, devices: map[string]*device{}, interval: 3, workers: make(chan struct{}, 20)}
	raw, e := os.ReadFile(path)
	if e == nil {
		var c config
		if json.Unmarshal(raw, &c) != nil {
			panic("Invalid Quantz Studio settings file")
		}
		s.farm = c.Farm
		if c.Interval >= 2 && c.Interval <= 60 {
			s.interval = c.Interval
		}
		for _, b := range c.Boards {
			if len(s.devices) >= s.limit() {
				break
			}
			d := &device{board: b, Metrics: M{}}
			if b.Model == "C1" {
				d.token, _ = keyring.Get(service, b.ID)
				d.http = client(b.Pin)
				if d.token == "" {
					d.Error = "Key unavailable. Pair this board again."
				}
			}
			s.devices[b.ID] = d
		}
	}
	return s
}
func (s *studio) limit() int {
	if s.farm {
		return 100
	}
	return 30
}
func writeFile(path string, data []byte) error {
	f, e := os.CreateTemp(filepath.Dir(path), ".quantz-")
	if e != nil {
		return e
	}
	defer os.Remove(f.Name())
	if _, e = f.Write(data); e == nil {
		e = f.Sync()
	}
	if x := f.Close(); e == nil {
		e = x
	}
	if e != nil {
		return e
	}
	return os.Rename(f.Name(), path)
}
func (s *studio) save() error {
	c := config{Farm: s.farm, Interval: s.interval}
	for _, d := range s.devices {
		if d.Remember {
			c.Boards = append(c.Boards, d.board)
		}
	}
	data, _ := json.MarshalIndent(c, "", "  ")
	return writeFile(s.path, data)
}
func (s *studio) scan() {
	s.Lock()
	if s.scanning {
		s.Unlock()
		return
	}
	s.scanning = true
	s.Unlock()
	go func() {
		ports := usbPorts()
		addr := discover()
		s.Lock()
		s.usb = ports
		s.lan = addr
		s.scanning = false
		s.Unlock()
	}()
}
func (s *studio) snapshot() M {
	s.Lock()
	defer s.Unlock()
	ds := []M{}
	for _, d := range s.devices {
		ds = append(ds, M{"id": d.ID, "name": d.Name, "model": d.Model, "address": d.Address, "metrics": d.Metrics, "last": d.Last, "error": d.Error, "remember": d.Remember})
	}
	return M{"devices": ds, "farm": s.farm, "limit": s.limit(), "interval": s.interval, "usb": s.usb, "lan": s.lan, "scanning": s.scanning, "folder": s.projects}
}
func (d *device) read() (M, error) {
	if d.Model == "M1" {
		return d.sampleUSB()
	}
	if d.token == "" {
		return nil, errors.New("Pair again to unlock this board")
	}
	return d.post("/status", M{})
}
func (s *studio) refresh(d *device) {
	if !d.io.TryLock() {
		return
	}
	defer d.io.Unlock()
	s.workers <- struct{}{}
	defer func() { <-s.workers }()
	s.Lock()
	active := s.devices[d.ID] == d
	s.Unlock()
	if !active {
		return
	}
	m, e := d.read()
	s.Lock()
	defer s.Unlock()
	if e != nil {
		d.Error = e.Error()
		return
	}
	d.Metrics = m
	d.Last = time.Now().UnixMilli()
	d.Error = ""
	if name, ok := m["name"].(string); ok && d.Model == "C1" {
		d.Name = name
	}
}
func (s *studio) run() {
	for i := 0; ; i++ {
		if i%5 == 0 {
			s.scan()
		}
		s.Lock()
		delay := s.interval
		for _, d := range s.devices {
			go s.refresh(d)
		}
		s.Unlock()
		time.Sleep(time.Duration(delay) * time.Second)
	}
}

type request struct {
	Action, ID, Name, Address, Pin, Token, Source, File, Command string
	Farm, Remember, Overwrite                                    bool
	Interval                                                     int
	Settings                                                     M
}

func (s *studio) pair(r request) error {
	s.Lock()
	usb := slices.Contains(s.usb, r.Address)
	s.Unlock()
	d := &device{board: board{Address: r.Address, Remember: r.Remember, Model: "C1"}}
	if r.Action == "usb" {
		if !usb {
			return errors.New("USB device no longer available. Scan again")
		}
		d.Model = "M1"
		d.Remember = true
	} else {
		d.Pin = cleanPin(r.Pin)
		if !validHost(r.Address) || !regexp.MustCompile("^[0-9a-f]{64}$").MatchString(d.Pin) || !regexp.MustCompile("^[0-9a-fA-F]{40}$").MatchString(r.Token) {
			return errors.New("Use an IP or .local address, SHA-256 fingerprint and 40-character access key")
		}
		d.http = client(d.Pin)
		d.token = r.Token
	}
	data, e := d.read()
	if e != nil {
		return e
	}
	d.Metrics = data
	d.Last = time.Now().UnixMilli()
	if d.Model == "M1" {
		d.ID = data["serial"].(string)
		d.Name = "M1 · " + d.ID[len(d.ID)-6:]
	} else {
		if _, ok := data["settings"].(M); !ok {
			return errors.New("Unexpected C1 status")
		}
		d.ID = "C1-" + d.Pin
		d.Name = "C1 · " + strings.ToUpper(d.Pin[:6])
		if name, ok := data["name"].(string); ok {
			d.Name = name
		}
	}
	s.Lock()
	defer s.Unlock()
	old := s.devices[d.ID]
	if old == nil && len(s.devices) >= s.limit() {
		return fmt.Errorf("Board limit reached (%d)", s.limit())
	}
	if old != nil && (d.Model == "M1" || data["name"] == nil) {
		d.Name = old.Name
	}
	if d.Model == "C1" && d.Remember {
		if e := keyring.Set(service, d.ID, r.Token); e != nil {
			return errors.New("Unable to save key. Unlock the system keychain or turn off Remember")
		}
	}
	s.devices[d.ID] = d
	if e := s.save(); e != nil {
		if old != nil {
			s.devices[d.ID] = old
		} else {
			delete(s.devices, d.ID)
		}
		return e
	}
	if old != nil && old.Remember && !d.Remember {
		keyring.Delete(service, d.ID)
	}
	return nil
}

var filename = regexp.MustCompile(`^[A-Za-z0-9][A-Za-z0-9_ .-]{0,67}\.(html|py|js|css|json|c|cpp|txt)$`)

func (s *studio) command(r request) (any, error) {
	if r.Action == "state" {
		return s.snapshot(), nil
	}
	if r.Action == "scan" {
		s.scan()
		return M{}, nil
	}
	if r.Action == "files" {
		entries, e := os.ReadDir(s.projects)
		names := []string{}
		for _, f := range entries {
			if f.Type().IsRegular() && filename.MatchString(f.Name()) {
				names = append(names, f.Name())
			}
		}
		return M{"files": names}, e
	}
	if r.Action == "save" || r.Action == "open" {
		if !filename.MatchString(r.File) {
			return nil, errors.New("Choose a simple filename ending in .html, .py, .js, .css, .json, .c, .cpp or .txt")
		}
		path := filepath.Join(s.projects, r.File)
		info, e := os.Lstat(path)
		if e == nil && !info.Mode().IsRegular() {
			return nil, errors.New("Select a regular file")
		}
		if r.Action == "open" {
			if e != nil {
				return nil, e
			}
			if info.Size() > 65536 {
				return nil, errors.New("Project exceeds 64 KiB")
			}
			raw, e := os.ReadFile(path)
			return M{"source": string(raw)}, e
		}
		if len(r.Source) > 65536 {
			return nil, errors.New("Project exceeds 64 KiB")
		}
		if e == nil && !r.Overwrite {
			return nil, errors.New("File already exists. Open it first or pick another name")
		}
		return M{}, writeFile(path, []byte(r.Source))
	}
	s.edit.Lock()
	defer s.edit.Unlock()
	if r.Action == "usb" || r.Action == "pair" {
		return M{}, s.pair(r)
	}
	s.Lock()
	if r.Action == "preferences" {
		defer s.Unlock()
		if !r.Farm && len(s.devices) > 30 {
			return nil, errors.New("Remove boards until 30 remain before disabling Farm Mode")
		}
		if r.Interval < 2 || r.Interval > 60 {
			return nil, errors.New("Choose 2–60 seconds")
		}
		s.farm = r.Farm
		s.interval = r.Interval
		return M{}, s.save()
	}
	d := s.devices[r.ID]
	s.Unlock()
	if d == nil {
		return nil, errors.New("Select a connected board")
	}
	d.io.Lock()
	defer d.io.Unlock()
	if r.Action == "forget" {
		s.Lock()
		defer s.Unlock()
		delete(s.devices, d.ID)
		if e := s.save(); e != nil {
			s.devices[d.ID] = d
			return nil, e
		}
		if d.Model == "C1" && d.Remember {
			if e := keyring.Delete(service, d.ID); e != nil && !errors.Is(e, keyring.ErrNotFound) {
				return nil, e
			}
		}
		return M{}, nil
	}
	if r.Action == "rename" {
		name := strings.TrimSpace(r.Name)
		if name == "" || utf8.RuneCountInString(name) > 48 || strings.ContainsAny(name, "\n\r\t") {
			return nil, errors.New("Use 1–48 characters")
		}
		if d.Model == "C1" && d.Metrics["studio"] != nil {
			if _, e := d.post("/studio/name", M{"name": name}); e != nil {
				return nil, e
			}
		}
		s.Lock()
		defer s.Unlock()
		d.Name = name
		return M{}, s.save()
	}
	if d.Model == "C1" {
		switch r.Action {
		case "publish":
			if len(r.Source) > 65536 {
				return nil, errors.New("Display exceeds 64 KiB")
			}
			return d.post("/studio/display", M{"source": r.Source})
		case "pull":
			return d.post("/studio/read", M{})
		case "settings":
			return d.post("/settings", r.Settings)
		}
	} else if r.Action == "console" {
		cmd := r.Command
		if cmd == "sync" {
			cmd = "clock " + time.Now().UTC().Format("20060102150405")
		} else if !slices.Contains([]string{"status", "clock", "slot", "version", "storage", "id", "ble on", "ble off", "ble read"}, cmd) {
			return nil, errors.New("Unsupported M1 command")
		}
		c, e := openUSB(d.Address)
		if e != nil {
			return nil, e
		}
		defer c.port.Close()
		if id, e := c.ask("id"); e != nil || id != d.ID {
			return nil, errors.New("Reconnect the selected M1")
		}
		line, e := c.ask(cmd)
		return M{"output": line}, e
	}
	return nil, errors.New("Unavailable on this board")
}
func (s *studio) handler(host, secret string) http.Handler {
	assets, _ := fs.Sub(files, "web")
	static := http.FileServer(http.FS(assets))
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Cache-Control", "no-store")
		w.Header().Set("X-Content-Type-Options", "nosniff")
		w.Header().Set("Content-Security-Policy", "default-src 'self'; frame-ancestors 'none'; script-src 'self' 'unsafe-inline'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; base-uri 'none'; object-src 'none'; form-action 'none'")
		if r.Host != host {
			http.Error(w, "Host", 403)
			return
		}
		if r.URL.Path != "/api" {
			static.ServeHTTP(w, r)
			return
		}
		if r.Method != "POST" || subtle.ConstantTimeCompare([]byte(r.Header.Get("X-Quantz")), []byte(secret)) != 1 {
			http.Error(w, "Session", 403)
			return
		}
		var q request
		if e := json.NewDecoder(http.MaxBytesReader(w, r.Body, 450000)).Decode(&q); e != nil {
			http.Error(w, "Input", 400)
			return
		}
		res, e := s.command(q)
		w.Header().Set("Content-Type", "application/json")
		if e != nil {
			w.WriteHeader(400)
			res = M{"error": e.Error()}
		}
		json.NewEncoder(w).Encode(res)
	})
}
func main() {
	root, e := os.UserConfigDir()
	if e != nil {
		panic(e)
	}
	home, e := os.UserHomeDir()
	if e != nil {
		panic(e)
	}
	dir := filepath.Join(root, service)
	projects := filepath.Join(home, "Documents", service)
	for _, p := range []string{dir, projects} {
		if e = os.MkdirAll(p, 0700); e != nil {
			panic(e)
		}
	}
	s := newStudio(filepath.Join(dir, "boards.json"), projects)
	listener, e := net.Listen("tcp4", "127.0.0.1:0")
	if e != nil {
		panic(e)
	}
	secret := make([]byte, 32)
	rand.Read(secret)
	token := hex.EncodeToString(secret)
	host := listener.Addr().String()
	srv := http.Server{Handler: s.handler(host, token), ReadHeaderTimeout: 5 * time.Second, ReadTimeout: 10 * time.Second, IdleTimeout: 30 * time.Second}
	go srv.Serve(listener)
	defer srv.Close()
	go s.run()
	window("http://" + host + "/#" + token)
}
