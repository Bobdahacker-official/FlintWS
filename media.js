// Append a read-only archive and relocate the hybrid image's backup GPT.
const ascii = (s) => new TextEncoder().encode(s);
function crc(buf) {
  let v = -1;
  for (let b of buf) {
    v ^= b;
    for (let j = 0; j < 8; j++) v = (v >>> 1) ^ (v & 1 ? 0xedb88320 : 0);
  }
  return ~v >>> 0;
}
export function mediaName(name) {
  return name
    .replace(/[^a-zA-Z0-9._+-]/g, "_")
    .replace(/^[.-]+/, "")
    .slice(-80)
    .replace(/^[.-]+/, "");
}
export async function attach(base, items) {
  if (!items.length) return base;
  let names = new Set();
  let length = 1024;
  for (let { file, name } of items) {
    if (!name || mediaName(name) !== name || names.has(name) || !file.size)
      throw Error("Use unique, nonempty filenames");
    names.add(name);
    length += 512 + Math.ceil(file.size / 512) * 512;
  }
  if (length > 129 * 1048576 || items.length > 64)
    throw Error("Limit is 64 files and 128 MiB");
  const s = new Uint8Array(
    base.length + Math.ceil((length + 32768) / 1048576) * 1048576,
  );
  s.set(base);
  let view = new DataView(s.buffer),
    p = base.length;
  const both = (i, n) => {
    view.setUint32(i, n, true);
    view.setUint32(i + 4, n);
  };
  for (let { file, name } of items) {
    let h = s.subarray(p, p + 512),
      put = (i, x) => h.set(ascii(x), i);
    put(0, name);
    put(100, "0000644");
    put(108, "0000000");
    put(116, "0000000");
    put(124, file.size.toString(8).padStart(11, "0"));
    put(136, "00000000000");
    put(148, "        ");
    put(156, "0");
    put(257, "ustar");
    put(263, "00");
    put(
      148,
      h
        .reduce((x, y) => x + y, 0)
        .toString(8)
        .padStart(6, "0") + "\0 ",
    );
    s.set(new Uint8Array(await file.arrayBuffer()), p + 512);
    p += 512 + Math.ceil(file.size / 512) * 512;
  }
  const record = 40960 + 686 + 132;
  if (
    s[record] !== 0 ||
    view.getUint32(592, true) !== 248 ||
    view.getUint32(596, true) !== 128
  )
    throw Error("Unexpected partition layout");
  s.set(base.slice(41188, 41221), record);
  s[record] = 46;
  s[record + 32] = 12;
  s.set(ascii("QUANTZ.TAR;1"), record + 33);
  both(record + 2, base.length / 2048);
  both(record + 10, length);
  both(32848, s.length / 2048);
  const sectors = s.length / 512;
  view.setUint32(458, sectors, true);
  const u64 = (at, n) => view.setBigUint64(at, BigInt(n), true);
  u64(1024 + 40, sectors - 65);
  const entries = s.subarray(1024, 32768),
    checksum = crc(entries);
  s.fill(0, base.length - 63 * 512, base.length);
  s.set(entries, s.length - 63 * 512);
  s.set(s.slice(512, 1024), s.length - 512);
  for (let start of [512, s.length - 512]) {
    let backup = start !== 512;
    u64(start + 24, backup ? sectors - 1 : 1);
    u64(start + 32, backup ? 1 : sectors - 1);
    u64(start + 48, sectors - 64);
    u64(start + 72, backup ? sectors - 63 : 2);
    view.setUint32(start + 88, checksum, true);
    view.setUint32(start + 16, 0, true);
    view.setUint32(start + 16, crc(s.subarray(start, start + 92)), true);
  }
  return s;
}
