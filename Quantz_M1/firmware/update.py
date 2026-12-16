"""Local USB updates. Keep the board powered and eject the J2 drive first."""
import argparse
import hashlib
import time
import zlib
import serial
from factory_image import A, B, IMAGES
from program import check


def query(link, text, prefix, timeout=5):
    link.write(text.encode("ascii")+b"\n")
    deadline = time.monotonic()+timeout
    while time.monotonic()<deadline:
        line = link.readline().decode("ascii","replace").strip()
        if line.startswith(prefix):
            return line
        if line in ("REJECTED","UPDATE ABORTED"):
            raise RuntimeError(line+" — eject storage and hold USER during update entry")
    raise TimeoutError("No response to "+text.split()[0])


def stage(link):
    current = query(link,"slot","SLOT ").split()
    if current[3]!="OK" or int(current[1],16) not in (A,B):
        raise ValueError("Running slot not confirmed")
    dest = B if int(current[1],16)==A else A
    app = (IMAGES / ("slot-b.bin" if dest==B else "slot-a.bin")).read_bytes()
    query(link,f"update {dest:x} {len(app)} {zlib.crc32(app):08x}","READY",12)
    print("Release USER. Writing the inactive slot.",flush=True)
    for pos in range(0,len(app),32):
        query(link,"data "+app[pos:pos+32].hex(),"OK")
    query(link,"commit","REBOOT")
    return dest,int(current[2])+1


def update_main(port):
    with serial.Serial(port,115200,timeout=.3,write_timeout=2) as link:
        identity=query(link,"id","QMF-")
        dest,generation=stage(link)
    deadline=time.monotonic()+40
    while time.monotonic()<deadline:
        time.sleep(2)
        try:
            with serial.Serial(port,115200,timeout=.3,write_timeout=2) as link:
                if query(link,"id","QMF-")!=identity:
                    raise RuntimeError("Device changed during reset")
                slot=query(link,"slot","SLOT ").split()
                if slot[3]=="OK":
                    if (int(slot[1],16),int(slot[2]))!=(dest,generation):
                        raise RuntimeError("Update rolled back. Original application is running.")
                    print(identity,"confirmed",slot[1],generation)
                    return
        except (serial.SerialException,TimeoutError):
            continue
    raise TimeoutError("Reconnect J1 and check the slot command")


def update_radio(port):
    from mpremote.transport_serial import SerialTransport
    transport=SerialTransport(port)
    data=(IMAGES/"radio.py").read_bytes()
    try:
        transport.enter_raw_repl()
        current=transport.eval("open('active').read().strip()")
        if current not in ("a","b"):
            raise ValueError("Unexpected radio slot")
        new="b" if current=="a" else "a"
        dest="radio_"+new+".py"
        transport.fs_writefile("candidate.tmp",data)
        transport.exec("import os,hashlib,binascii,machine")
        digest=transport.eval("binascii.hexlify(hashlib.sha256(open('candidate.tmp','rb').read()).digest()).decode()")
        if digest!=hashlib.sha256(data).hexdigest():
            raise ValueError("Radio readback mismatch")
        transport.exec("os.rename('candidate.tmp',%r)" % dest)
        transport.fs_writefile("pending.tmp",new.encode())
        transport.exec("os.rename('pending.tmp','pending')")
        transport.exec_raw_no_follow("machine.reset()")
    finally:
        transport.close()
    print("Radio trial staged. Wait 10 seconds, then check status on J1 for slot",new)


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("target", choices=("main","radio"))
    parser.add_argument("port")
    args=parser.parse_args()
    check()
    (update_main if args.target=="main" else update_radio)(args.port)
