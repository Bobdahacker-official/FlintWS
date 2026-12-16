"""Program one Rev E assembly with a connected ST-Link and XIAO USB service port."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import struct
import subprocess
import sys
import time

IMAGES = Path(__file__).resolve().parent / "images"


def check():
    expected = {"quantz-e.bin", "quantz-e.hex", "xiao-c3-factory.bin"}
    for line in (IMAGES / "SHA256SUMS").read_text().splitlines():
        digest, name = line.split()
        expected.remove(name)
        if hashlib.sha256((IMAGES / name).read_bytes()).hexdigest() != digest:
            raise ValueError("Checksum mismatch for " + name)
    if expected:
        raise ValueError("Incomplete image manifest")
    app = (IMAGES / "quantz-e.bin").read_bytes()
    vectors = struct.unpack_from("<118I", app)
    if vectors[0] != 0x20020000:
        raise ValueError("Unexpected STM32 initial stack")
    handlers = [vectors[i] for i in (1, 11, 14, 15, 53, 117)]
    if len(set(handlers)) != len(handlers) or any(
        not entry & 1 or not 0x08000000 <= entry < 0x08000000 + len(app) for entry in handlers
    ):
        raise ValueError("Invalid STM32 interrupt vectors")
    esp = (IMAGES / "xiao-c3-factory.bin").read_bytes()
    if len(esp) != 0x400000 or esp[0] != 0xE9 or esp[0x10000] != 0xE9 or esp[12] != 5:
        raise ValueError("Expected the 4 MiB ESP32-C3 factory image")
    print("Release checksums and boot headers OK")


def program(port):
    cube = shutil.which("STM32_Programmer_CLI")
    if not cube:
        raise SystemExit("Add STM32CubeProgrammer's bin directory to PATH")
    esp = [sys.executable, "-m", "esptool", "--chip", "esp32c3", "--port", port]
    image = str(IMAGES / "xiao-c3-factory.bin")
    # Check both programming connections before starting either write.
    subprocess.run([cube, "-c", "port=SWD", "freq=1000"], check=True)
    subprocess.run(esp + ["flash-id"], check=True)
    subprocess.run(esp + ["write-flash", "0x0", image], check=True)
    subprocess.run(esp + ["verify-flash", "0x0", image], check=True)
    subprocess.run([cube, "-c", "port=SWD", "freq=1000", "-w",
                    str(IMAGES / "quantz-e.bin"), "0x08000000", "-v", "-rst"], check=True)
    print("Both writes and readbacks completed")


def probe(port):
    import serial
    with serial.Serial(port, 115200, timeout=0.3, write_timeout=2) as console:
        for command in ("version", "status", "ble on", "ble off", "scan"):
            deadline = time.monotonic() + 15
            console.write((command + "\n").encode())
            while time.monotonic() < deadline:
                line = console.readline().decode("utf8", "replace").strip()
                if command == "version" and line.startswith("Quantz M1 Rev E / FreeRTOS V"):
                    print(line)
                    break
                if not line.startswith("{"):
                    continue
                result = json.loads(line)
                if "error" in result:
                    raise RuntimeError(result["error"])
                if command == "status" and result.get("radio", "").startswith("Quantz-"):
                    print("Radio link OK")
                    break
                if command == "ble on" and str(result.get("ble")).startswith("Quantz-"):
                    print("BLE advertising enabled")
                    break
                if command == "ble off" and result.get("ble") is False:
                    print("BLE disabled")
                    break
                if command == "scan" and isinstance(result.get("networks"), list):
                    print("Wi-Fi scan completed,", len(result["networks"]), "networks")
                    console.write(b"leave\n")
                    break
            else:
                raise TimeoutError("No expected response to " + command)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--factory", metavar="USB3", help="replace the complete radio flash and program U1 over SWD")
    mode.add_argument("--probe", metavar="USB1", help="exercise a newly programmed board through J1")
    args = parser.parse_args()
    check()
    if args.factory:
        program(args.factory)
    elif args.probe:
        probe(args.probe)
