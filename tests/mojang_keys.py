"""Let the isolated Fabric test JVM retrieve Mojang's public keys via HTTPS_PROXY."""

import json
from contextlib import contextmanager
from http.server import BaseHTTPRequestHandler, HTTPServer
from threading import Event, Thread
from urllib.request import getproxies, proxy_bypass, urlopen

HOST = "api.minecraftservices.com"


@contextmanager
def key_connection():
    # Authlib explicitly uses a direct connection even with JVM proxy flags.
    if not getproxies().get("https") or proxy_bypass(HOST):
        yield []
        return

    delivered = Event()

    class Keys(BaseHTTPRequestHandler):
        def do_GET(self):
            if self.path != "/publickeys":
                self.send_error(404)
                return
            try:
                with urlopen(f"https://{HOST}/publickeys", timeout=12) as response:
                    payload = response.read()
                keys = json.loads(payload)
                for field in ("profilePropertyKeys", "playerCertificateKeys"):
                    if not keys[field] or not all(
                        key["publicKey"] for key in keys[field]
                    ):
                        raise ValueError(f"Missing {field}")
            except (OSError, ValueError, KeyError, TypeError) as exc:
                self.log_error("Mojang key retrieval failed: %s", exc)
                self.send_error(502)
                return
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(payload)))
            self.end_headers()
            self.wfile.write(payload)
            delivered.set()

    with HTTPServer(("127.0.0.1", 0), Keys) as relay:
        worker = Thread(target=relay.serve_forever, daemon=True)
        worker.start()
        try:
            yield [
                "-Dminecraft.api.session.host=https://sessionserver.mojang.com",
                "-Dminecraft.api.profiles.host=https://api.mojang.com",
                f"-Dminecraft.api.services.host=http://127.0.0.1:{relay.server_port}",
            ]
            if not delivered.is_set():
                raise RuntimeError("Fabric did not retrieve Mojang public keys")
        finally:
            relay.shutdown()
            worker.join()
