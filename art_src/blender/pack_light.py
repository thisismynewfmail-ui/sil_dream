"""Write one tall EXR the engine imports as a texture array."""
import os, sys
import numpy as np
T, O = sys.argv[1], sys.argv[2]
out = []
for g in range(4):
    a = np.load(os.path.join(T, "dn%d.npy" % g)).astype(np.float32)
    q = a.astype(np.float16).view(np.uint16)          # drop mantissa bits nobody can see; the file halves
    a = ((q + 8) & 0xFFF0).astype(np.uint16).view(np.float16).astype(np.float32)
    out.append(np.clip(a, 0, 60))
tall = np.concatenate(out, 0).astype(np.float16)


def write_exr(p, im):
    """Minimal scanline half-float EXR, ZIP compressed."""
    import struct, zlib
    h, w, _ = im.shape
    s = lambda x: x.encode() + b"\0"
    at = lambda n, t, v: s(n) + s(t) + struct.pack("<i", len(v)) + v
    ch = b"".join(s(c) + struct.pack("<iiii", 1, 0, 1, 1) for c in "BGR") + b"\0"
    box = struct.pack("<iiii", 0, 0, w - 1, h - 1)
    hd = struct.pack("<ii", 20000630, 2) + at("channels", "chlist", ch) + at("compression", "compression", b"\3") + at("dataWindow", "box2i", box) + at("displayWindow", "box2i", box) + at("lineOrder", "lineOrder", b"\0") + at("pixelAspectRatio", "float", struct.pack("<f", 1)) + at("screenWindowCenter", "v2f", struct.pack("<ff", 0, 0)) + at("screenWindowWidth", "float", struct.pack("<f", 1)) + b"\0"
    blocks = []
    for y in range(0, h, 16):
        b = im[y:y + 16][:, :, ::-1].transpose(0, 2, 1).tobytes()
        u = np.frombuffer(b, np.uint8)
        t = np.concatenate([u[0::2], u[1::2]]).astype(np.int16)
        d = np.empty_like(t); d[0] = t[0]; d[1:] = (t[1:] - t[:-1] + 128 + 256) & 255
        z = zlib.compress(d.astype(np.uint8).tobytes(), 6)
        blocks.append((y, z if len(z) < len(b) else b))
    off, tab = len(hd) + 8 * len(blocks), []
    for y, z in blocks:
        tab.append(off); off += 8 + len(z)
    with open(p, "wb") as f:
        f.write(hd + struct.pack("<%dQ" % len(tab), *tab))
        for y, z in blocks:
            f.write(struct.pack("<ii", y, len(z)) + z)


write_exr(os.path.join(O, "hotel.exr"), tall)
print("[sd] hotel.exr", tall.shape, os.path.getsize(os.path.join(O, "hotel.exr")) // 1024, "KB  p50 %.3f p99 %.2f" % (np.median(tall[tall > 0]), np.percentile(tall[tall > 0], 99)))
