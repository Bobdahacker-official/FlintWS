"""Read the physical UID, set UTC, check storage and radio, then issue a unit label."""
import argparse
from datetime import datetime,timezone
import hashlib
import json
from pathlib import Path
import re
import serial
import qrcode
from program import check, IMAGES, probe
from update import query


def label(serial_number):
    if not re.fullmatch(r"QMF-[0-9A-F]{24}",serial_number) or len(set(serial_number[4:]))==1:
        raise ValueError("Invalid 96-bit device UID")
    qr=qrcode.QRCode(error_correction=qrcode.constants.ERROR_CORRECT_Q,border=4)
    qr.add_data(serial_number)
    matrix=qr.get_matrix()
    path="".join(f"M{x} {y}h1v1h-1z" for y,row in enumerate(matrix) for x,on in enumerate(row) if on)
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="48mm" height="19mm" viewBox="0 0 480 190">
<rect width="480" height="190" fill="white"/>
<path d="{path}" transform="translate(5 5) scale({180/len(matrix)})"/>
<g font-family="monospace" fill="black" x="195">
<text x="195" y="51" font-size="25" font-weight="bold">QUANTZ M1</text>
<text x="195" y="86" font-size="19">REV F  /  QMF-</text>
<text x="195" y="125" font-size="14">{serial_number[4:]}</text>
<text x="195" y="160" font-size="14">5 V IN · USB-C 1</text></g></svg>'''


def issue(directory,identity,report):
    image=label(identity)
    folder=directory/identity
    folder.mkdir(parents=True,exist_ok=False)
    (folder/"label.svg").write_text(image)
    (folder/"record.json").write_text(json.dumps(report,indent=2)+"\n")
    print("Print at 100% and scan back",folder/"label.svg")


def provision(port,directory):
    probe(port)
    with serial.Serial(port,115200,timeout=.5,write_timeout=2) as link:
        identity=query(link,"id","QMF-")
        now=datetime.now(timezone.utc).strftime("%Y%m%d%H%M%S")
        query(link,"clock "+now,"UTC "+now)
        stamp=query(link,"clock","UTC ")
        if stamp[4:] < now:
            raise ValueError("RTC readback failure")
        blocks=int(query(link,"storage","NAND ").split()[1])
        if blocks*512<8_000_000_000:
            raise ValueError("Onboard storage insufficient")
        radio=json.loads(query(link,"status","{"))
        slot=query(link,"slot","SLOT ")
        if not slot.endswith(" OK") or not radio.get("radio","").startswith("Quantz-"):
            raise ValueError("Boot confirmation or radio test failed")
    issue(directory,identity,dict(serial=identity,utc=stamp[4:],blocks=blocks,slot=slot,
          radio=radio["radio"],manifest=hashlib.sha256((IMAGES/"SHA256SUMS").read_bytes()).hexdigest()))


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("port")
    parser.add_argument("registry",type=Path,help="Shared factory directory. Duplicate serials are rejected.")
    args=parser.parse_args()
    check()
    provision(args.port,args.registry)
