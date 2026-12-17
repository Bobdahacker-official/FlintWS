# Quantz C1 · Rev A2

**[Download the KiCad project](https://github.com/Bobdahacker-official/FlintWS/raw/refs/heads/quantz-c1-rev-a/Quantz_C1/Hardware/Quantz-C1-KiCad.zip)** · [PCB](Quantz_C1/Hardware/C1.kicad_pcb) · [Schematic](Quantz_C1/Hardware/C1.pdf) · [Parts](Quantz_C1/Hardware/BOM.csv) · [Pin review](Quantz_C1/Hardware/PinReview.csv) · [Fabrication](Quantz_C1/Hardware/C1-Fabrication.zip) · [Assembly](Quantz_C1/Hardware/C1-Assembly.zip)

[![Quantz C1 bare carrier](Quantz_C1/Hardware/gallery/bare-photo.webp)](Quantz_C1/Hardware/)

The 114 × 96 mm C1 carrier connects an eight-core CM3588 to PCIe x4 NVMe, AX210 wireless, 2.5 Gb Ethernet, dual HDMI and four USB-A ports. A separate USB-C data port handles recovery. The rear USB-C input requires a fixed 12 V, 3 A PD profile.

[Hardware](Quantz_C1/Hardware/) · [Case](Quantz_C1/Case/) · [Full assembly](Quantz_C1/Full/) · [Gallery](Quantz_C1/Hardware/gallery/) · [Offline 3D viewer](https://github.com/Bobdahacker-official/FlintWS/raw/refs/heads/quantz-c1-rev-a/Quantz_C1/Studio/Quantz-C1-Studio.html?download=1) · [Linux and firmware](Quantz_C1/)

---

# FlintWS

FlintWS serves static websites and proxies application traffic with configurable load balancing, virtual hosts, authentication, redirects, and request limits.

See [gateway configuration and research sources](FEATURES.md) for the new routing features. Set `FLINTWS_CONFIG=/path/to/config.json` to load gateway settings at startup.

[Flint Security](FlintSecurity/README.md) now verifies browser connections before serving site content or proxying application requests. It is enabled by default, uses real server-validated challenges, and includes optional Cloudflare Turnstile integration. Its plain white verification page uses a red STOP banner and a checkbox. The readiness endpoint remains available to probes.

## Run it

```sh
npm start
```

The server listens on `0.0.0.0:3000` by default. Set `HOST`, `PORT`, or `FLINTWS_ROOT` when a different bind address, port, or public directory is needed.

```sh
PORT=8080 npm start
FLINTWS_ROOT=/srv/site PORT=8080 npm start
```

`GET /healthz` returns a JSON readiness response, and `GET /api/info` returns service metadata. Other GET and HEAD requests serve files from `public/` with MIME types, ETags, conditional responses, and traversal protection.

## Serving features

Text, JSON, JavaScript, and SVG files of at least 1 KiB are compressed with Brotli or gzip according to the client's Accept-Encoding preferences. Range requests retain the original representation so downloads can resume. Compression streams without buffering entire files.

Set `FLINTWS_SPA=true` to serve `index.html` for missing extensionless routes, supporting browser navigation in single-page apps. Missing assets still return 404. Directories with an index redirect to a trailing slash so relative asset links resolve correctly.

Set `FLINTWS_CACHE_SECONDS=300` to permit five minutes of browser caching. The default forces revalidation on each request. Set `FLINTWS_CORS_ORIGIN=https://app.example.com` (or `*` for public resources) to enable cross-origin reads and OPTIONS preflight responses. Credentials are never enabled by the server.

## Deployment

Run on Node.js 24 LTS under a process supervisor, or build the included container:

```sh
docker build -t flintws .
docker run --init --read-only --cap-drop=ALL --security-opt=no-new-privileges -p 3000:3000 flintws
```

The container runs as the unprivileged `node` user and checks `/healthz`. Put a TLS-terminating reverse proxy in front of the HTTP listener. Use a dedicated, read-only public directory containing only files intended for publication; directory listings and dotfiles are blocked. Keep that directory immutable while the process runs and deploy replacements by restarting the process.

Downloads stream with backpressure and stop when clients disconnect. Single byte ranges support resumable downloads. Files use revalidation caching with weak ETags and Last-Modified timestamps; HTML changes become visible on the next request. Request headers are limited to 16 KiB, headers must arrive within 15 seconds, and requests have a 30-second receive timeout. Idle keep-alive connections close after 5 seconds.

SIGTERM and SIGINT stop accepting connections and allow active requests up to 10 seconds to finish before closing them. Access logs are JSON lines on stdout; server errors go to stderr. Startup fails if the public directory is invalid or the port is outside 0–65535.

## Verify it

```sh
npm test
npm run check
```
