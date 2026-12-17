"""Exercise the actual API over TLS on loopback, with sensor fixture data."""

import os, ssl, sys, tempfile, subprocess, threading
from pathlib import Path
from playwright.sync_api import sync_playwright

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "OS"))
import c1

with tempfile.TemporaryDirectory() as tmp, sync_playwright() as pw:
    c1.secret = os.urandom(16).hex()
    c1.CONFIG = Path(tmp) / "test.json"
    c1.health = dict(
        cpu=58,
        cores="0-7",
        cap=100,
        watts=21,
        energy=dict(average_w=18, joules=1800, seconds=100, gaps=0),
        controller=dict(fan=60, sink=45, rpm=1530),
        clusters=[
            dict(cores="0 1 2 3", mhz=1800, cap=1800),
            dict(cores="4 5", mhz=2208, cap=2400),
            dict(cores="6 7", mhz=2304, cap=2400),
        ],
    )
    subprocess.run(
        [
            "openssl",
            "req",
            "-x509",
            "-newkey",
            "ec",
            "-pkeyopt",
            "ec_paramgen_curve:P-256",
            "-nodes",
            "-subj",
            "/CN=localhost",
            "-days",
            "1",
            "-out",
            "cert",
            "-keyout",
            "key",
        ],
        cwd=tmp,
        check=True,
    )
    context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    context.load_cert_chain(Path(tmp) / "cert", Path(tmp) / "key")
    server = c1.ThreadingHTTPServer(("127.0.0.1", 0), c1.Handler)
    server.socket = context.wrap_socket(
        server.socket, server_side=True, do_handshake_on_connect=False
    )
    threading.Thread(target=server.serve_forever, daemon=True).start()
    browser = pw.chromium.launch(executable_path=os.environ.get("CHROMIUM"))
    try:
        for width in (360, 1280):
            page = browser.new_page(
                viewport={"width": width, "height": 870},
                has_touch=width == 360,
                ignore_https_errors=True,
            )
            page.set_default_timeout(30000)
            page.goto("https://127.0.0.1:%d" % server.server_port)
            page.fill("#key", c1.secret)
            page.click("#login button")
            page.wait_for_selector("#clusters meter")
            assert page.locator("meter").count() == 3
            assert "0.500 Wh" in page.inner_text("#energy")
            assert "1530 rpm" in page.inner_text("#stats")
            assert page.evaluate("document.documentElement.scrollWidth<=innerWidth")
            page.select_option("#mode", "quiet")
            page.fill("#floor", "53")
            page.click("#tune button")
            page.wait_for_selector('#message:text("Settings saved.")')
            assert c1.settings["mode"] == "quiet" and c1.settings["floor"] == 53
            page.click("#logout")
            page.wait_for_selector("#login")
            page.close()
    finally:
        browser.close()
        server.shutdown()
        server.server_close()
print("Phone and desktop dashboard checks passed.")
