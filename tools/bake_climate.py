"""Bake Daggerfall's climate map into Data/WorldClimate.rvdata2.

Reads ARENA2/CLIMATE.PAK from your own Daggerfall install and downsamples the
1001x500 climate grid to the overworld size (default 320x160, the same ratio
as the original travel map: 1 tile = 3.125 world-map pixels). Each tile takes
the most common climate code among the source pixels it covers.

Output is a Ruby-Marshal String (W*H bytes, row-major, raw climate codes
223..232) so the game can read it with load_data, also from an encrypted build.

  python tools/bake_climate.py "<...>/DAGGER/ARENA2" [--size 320x160] [--preview out.png]

CLIMATE.PAK layout: 500 little-endian uint32 row offsets, then each row is
RLE triples (uint16 count, uint8 value) summing to 1001 pixels.
"""
import argparse
import collections
import os
import struct

SRC_W, SRC_H = 1001, 500
WORLD_W = 1000  # the travel map / heightmap use 1000 columns; column 1000 is padding

CLIMATE_NAMES = {
    223: "ocean", 224: "desert", 225: "desert2", 226: "mountain", 227: "rainforest",
    228: "swamp", 229: "subtropical", 230: "mountain_woods", 231: "woodlands",
    232: "haunted_woodlands",
}


def read_pak(path):
    d = open(path, "rb").read()
    offsets = struct.unpack_from("<%dI" % SRC_H, d, 0)
    rows = []
    for y in range(SRC_H):
        pos, row = offsets[y], bytearray()
        while len(row) < SRC_W:
            count, value = struct.unpack_from("<HB", d, pos)
            pos += 3
            row.extend([value] * count)
        if len(row) != SRC_W:
            raise ValueError("row %d decodes to %d pixels" % (y, len(row)))
        rows.append(row)
    return rows


def downsample(rows, w, h):
    out = bytearray()
    for ty in range(h):
        y0, y1 = ty * SRC_H // h, max(ty * SRC_H // h + 1, (ty + 1) * SRC_H // h)
        for tx in range(w):
            x0, x1 = tx * WORLD_W // w, max(tx * WORLD_W // w + 1, (tx + 1) * WORLD_W // w)
            c = collections.Counter()
            for y in range(y0, y1):
                c.update(rows[y][x0:x1])
            out.append(c.most_common(1)[0][0])
    return bytes(out)


def marshal_string(b):
    n = len(b)
    if n < 123:
        ln = bytes([n + 5])
    else:
        raw = n.to_bytes((n.bit_length() + 7) // 8, "little")
        ln = bytes([len(raw)]) + raw
    return b"\x04\x08\x22" + ln + b


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("arena2")
    ap.add_argument("--size", default="320x160")
    ap.add_argument("--out", default=os.path.join("Data", "WorldClimate.rvdata2"))
    ap.add_argument("--preview")
    a = ap.parse_args()
    w, h = (int(v) for v in a.size.lower().split("x"))

    data = downsample(read_pak(os.path.join(a.arena2, "CLIMATE.PAK")), w, h)
    with open(a.out, "wb") as f:
        f.write(marshal_string(data))
    counts = collections.Counter(data)
    print("wrote %s (%dx%d)" % (a.out, w, h))
    for k, v in sorted(counts.items()):
        print("  %3d %-18s %6d tiles" % (k, CLIMATE_NAMES.get(k, "?"), v))

    if a.preview:
        from PIL import Image
        import random
        random.seed(1)
        pal = {k: tuple(random.randrange(40, 256) for _ in range(3)) for k in CLIMATE_NAMES}
        pal[223] = (30, 60, 140)
        im = Image.new("RGB", (w, h))
        im.putdata([pal.get(v, (255, 0, 255)) for v in data])
        im.save(a.preview)
        print("preview:", a.preview)


if __name__ == "__main__":
    main()
