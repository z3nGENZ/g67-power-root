#!/usr/bin/env python3
"""Minimal DTBO (dt.img) list/extract/repack tool."""
import struct, sys, os

MAGIC = 0xD7B7AB1E

def read_dtbo(path):
    data = open(path, 'rb').read()
    magic, total, hsize, esize, count, eoff, page, ver = struct.unpack('>8I', data[:32])
    assert magic == MAGIC, f"bad magic {magic:#x}"
    entries = []
    for i in range(count):
        off = eoff + i * esize
        dt_size, dt_off, eid, rev, c0, c1, c2, c3 = struct.unpack('>8I', data[off:off+32])
        entries.append(dict(size=dt_size, off=dt_off, id=eid, rev=rev, custom=(c0, c1, c2, c3)))
    return data, entries, page

def cmd_list(path):
    data, entries, page = read_dtbo(path)
    print(f"page_size={page} entries={len(entries)}")
    for i, e in enumerate(entries):
        print(f"[{i}] size={e['size']} off={e['off']} id={e['id']:#x} rev={e['rev']:#x} custom={e['custom']}")

def cmd_extract(path, outdir):
    data, entries, page = read_dtbo(path)
    os.makedirs(outdir, exist_ok=True)
    for i, e in enumerate(entries):
        open(os.path.join(outdir, f"fdt-{i}.dtb"), 'wb').write(data[e['off']:e['off']+e['size']])
    print(f"extracted {len(entries)} FDTs to {outdir}")

def cmd_repack(orig_path, fdt_dir, out_path):
    """Rebuild a dtbo using the original's entry metadata, with FDT blobs from fdt_dir (fdt-<i>.dtb)."""
    data, entries, page = read_dtbo(orig_path)
    blobs = []
    for i, e in enumerate(entries):
        p = os.path.join(fdt_dir, f"fdt-{i}.dtb")
        blobs.append(open(p, 'rb').read())
    header_size = 32
    entry_size = 32
    entries_off = header_size
    cur = header_size + entry_size * len(entries)
    # align each blob offset to page? Original blobs are usually contiguous; keep 8-byte alignment.
    offs = []
    for b in blobs:
        if cur % 8:
            cur += 8 - (cur % 8)
        offs.append(cur)
        cur += len(b)
    total = cur
    out = bytearray()
    out += struct.pack('>8I', MAGIC, total, header_size, entry_size, len(entries), entries_off, page, 0)
    for i, e in enumerate(entries):
        out += struct.pack('>8I', len(blobs[i]), offs[i], e['id'], e['rev'], *e['custom'])
    for i, b in enumerate(blobs):
        if len(out) < offs[i]:
            out += b'\x00' * (offs[i] - len(out))
        out += b
    open(out_path, 'wb').write(bytes(out))
    print(f"wrote {out_path} ({len(out)} bytes)")

if __name__ == '__main__':
    cmd = sys.argv[1]
    if cmd == 'list':
        cmd_list(sys.argv[2])
    elif cmd == 'extract':
        cmd_extract(sys.argv[2], sys.argv[3])
    elif cmd == 'repack':
        cmd_repack(sys.argv[2], sys.argv[3], sys.argv[4])
