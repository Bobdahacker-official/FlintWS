// These two images use one ISO9660 sector per boot configuration file.
export function personalize(iso, r) {
  const view = new DataView(iso.buffer, iso.byteOffset, iso.byteLength);
  const enc = new TextEncoder(),
    dec = new TextDecoder();
  const label = (r.volume || r.name).toUpperCase().replace(/[^A-Z0-9_]/g, "_");
  iso.set(enc.encode(label.padEnd(32)), 32808);
  const delay = Number(r.delay || 1);
  const title = [r.name, r.version].filter(Boolean).join(" ");
  function visit(lba) {
    let pos = lba * 2048;
    while (pos < (lba + 1) * 2048 && iso[pos]) {
      const name = dec.decode(iso.subarray(pos + 33, pos + 33 + iso[pos + 32]));
      const sector = view.getUint32(pos + 2, true);
      if (["BOOT", "GRUB", "SYSLINUX"].includes(name)) visit(sector);
      if (["GRUB.CFG;1", "SYSLINUX.CFG;1"].includes(name)) {
        const p = sector * 2048;
        const orig = dec.decode(
          iso.subarray(p, p + view.getUint32(pos + 10, true)),
        );
        let config = orig
          .replace("Linux virt", title)
          .replace("TIMEOUT 10", "TIMEOUT " + delay * 10)
          .replace("set timeout=1", "set timeout=" + delay);
        if (name === "SYSLINUX.CFG;1")
          config = config.replace("PROMPT 1", "SAY " + title + "\nPROMPT 1");
        config = config.replace(
          " quiet ",
          (r.verbose ? " " : " quiet ") +
            (r.graphics === "Compatibility" ? "nomodeset " : "") +
            (r.serial ? "console=tty0 console=ttyS0,115200 " : ""),
        );
        const encoded = enc.encode(config);
        if (encoded.length > 2048) throw Error("Boot config exceeds sector");
        iso.fill(0, p, p + 2048);
        iso.set(encoded, p);
        view.setUint32(pos + 10, encoded.length, true);
        view.setUint32(pos + 14, encoded.length);
      }
      pos += iso[pos];
    }
  }
  visit(20);
}
