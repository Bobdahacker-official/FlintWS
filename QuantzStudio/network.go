package main

import (
	"bytes"
	"crypto/sha256"
	"crypto/tls"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"golang.org/x/net/dns/dnsmessage"
	"io"
	"net"
	"net/http"
	"regexp"
	"sort"
	"strings"
	"sync"
	"time"
)

// Send legacy unicast-response DNS-SD queries from an ephemeral port on each
// interface. No IP sweep, no credentials until the owner supplies a pin.
func discover() []string {
	ifaces, _ := net.Interfaces()
	found := make(map[string]bool)
	var mu sync.Mutex
	var wg sync.WaitGroup
	var q dnsmessage.Message
	q.Header.ID = 271
	q.Questions = []dnsmessage.Question{{Name: dnsmessage.MustNewName("_quantz._tcp.local."), Type: dnsmessage.TypePTR, Class: dnsmessage.ClassINET}}
	data, _ := q.Pack()
	for _, face := range ifaces {
		if face.Flags&net.FlagUp == 0 || face.Flags&net.FlagMulticast == 0 {
			continue
		}
		addrs, _ := face.Addrs()
		for _, a := range addrs {
			ip, _, _ := net.ParseCIDR(a.String())
			if ip.To4() == nil || ip.IsLoopback() {
				continue
			}
			wg.Add(1)
			go func() {
				defer wg.Done()
				c, e := net.ListenUDP("udp4", &net.UDPAddr{IP: ip})
				if e != nil {
					return
				}
				defer c.Close()
				c.SetDeadline(time.Now().Add(1750 * time.Millisecond))
				if _, e = c.WriteToUDP(data, &net.UDPAddr{IP: net.IPv4(224, 0, 0, 251), Port: 5353}); e != nil {
					return
				}
				buf := make([]byte, 8192)
				for {
					n, src, e := c.ReadFromUDP(buf)
					if e != nil {
						return
					}
					var m dnsmessage.Message
					if src.Port != 5353 || m.Unpack(buf[:n]) != nil || !m.Header.Response {
						continue
					}
					for _, r := range m.Answers {
						if _, ok := r.Body.(*dnsmessage.PTRResource); ok && strings.EqualFold(r.Header.Name.String(), "_quantz._tcp.local.") && r.Header.TTL > 0 {
							mu.Lock()
							if len(found) < 128 {
								found[src.IP.String()] = true
							}
							mu.Unlock()
						}
					}
				}
			}()
		}
	}
	wg.Wait()
	list := []string{}
	for addr := range found {
		list = append(list, addr)
	}
	sort.Strings(list)
	return list
}

func cleanPin(pin string) string {
	pin = strings.TrimSpace(pin)
	if i := strings.LastIndex(pin, "="); i >= 0 {
		pin = pin[i+1:]
	}
	return strings.ToLower(strings.NewReplacer(":", "", " ", "", "-", "").Replace(pin))
}
func validHost(h string) bool {
	if ip := net.ParseIP(h); ip != nil {
		return !ip.IsMulticast() && !ip.IsUnspecified()
	}
	return len(h) < 254 && regexp.MustCompile(`(?i)^[a-z0-9][a-z0-9.-]*\.local$`).MatchString(h)
}
func client(pin string) *http.Client {
	// The setup card authenticates the board's self-signed leaf certificate.
	cfg := &tls.Config{MinVersion: tls.VersionTLS12, InsecureSkipVerify: true, VerifyConnection: func(s tls.ConnectionState) error {
		if len(s.PeerCertificates) == 0 {
			return errors.New("Missing C1 certificate")
		}
		hash := sha256.Sum256(s.PeerCertificates[0].Raw)
		if hex.EncodeToString(hash[:]) != pin {
			return errors.New("Certificate does not match the setup card")
		}
		return nil
	}}
	return &http.Client{Timeout: 5 * time.Second, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }, Transport: &http.Transport{TLSClientConfig: cfg, IdleConnTimeout: 15 * time.Second, MaxIdleConnsPerHost: 1}}
}
func (d *device) post(path string, payload any) (M, error) {
	b, e := json.Marshal(payload)
	if e != nil {
		return nil, e
	}
	req, e := http.NewRequest("POST", "https://"+net.JoinHostPort(d.Address, "8443")+path, bytes.NewReader(b))
	if e != nil {
		return nil, e
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Authorization", "Bearer "+d.token)
	res, e := d.http.Do(req)
	if e != nil {
		return nil, e
	}
	defer res.Body.Close()
	switch res.StatusCode {
	case 403:
		return nil, errors.New("Access key rejected. Pair again with the setup card")
	case 400, 404:
		return nil, errors.New("Command rejected. Check the settings and C1 Studio service version")
	case 200:
	default:
		return nil, fmt.Errorf("C1 returned HTTP %d", res.StatusCode)
	}
	var data M
	if e = json.NewDecoder(io.LimitReader(res.Body, 450000)).Decode(&data); e != nil || data == nil {
		return nil, errors.New("Invalid C1 reply")
	}
	return data, nil
}
