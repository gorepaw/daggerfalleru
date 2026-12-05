"""Read/write RPG Maker VX Ace Data/Scripts.rvdata2 without the editor.

Scripts.rvdata2 is a Ruby Marshal dump of:  [[id, name, zlib(code)], ...]
This module implements just enough of Ruby Marshal 4.8 for that structure.

Usage (run from the project root, with the RPG Maker editor CLOSED):
  python tools/rvscripts.py list
  python tools/rvscripts.py roundtrip             # sanity check: parse + re-dump == original bytes
  python tools/rvscripts.py extract <outdir>      # dump every script to <outdir>/NNN_name.rb
  python tools/rvscripts.py show <name>           # print one script's code
  python tools/rvscripts.py set <name> <file.rb> [--before <name>]
        # replace the script called <name> with file contents, or insert it
        # (above the entry named by --before, default "▼ Main Process")
"""
import io
import os
import random
import re
import sys
import zlib

PATH = os.path.join("Data", "Scripts.rvdata2")


class RStr:
    """A Ruby String: raw bytes plus optional instance vars (e.g. encoding)."""

    def __init__(self, data, ivars=None):
        self.data = data
        self.ivars = ivars  # list of (symbol, value) or None

    def text(self):
        return self.data.decode("utf-8")


class Reader:
    def __init__(self, b):
        self.f = io.BytesIO(b)
        self.syms = []

    def byte(self):
        return self.f.read(1)[0]

    def fixnum(self):
        c = self.byte()
        if c > 127:
            c -= 256
        if c == 0:
            return 0
        if 5 < c < 128:
            return c - 5
        if -129 < c < -5:
            return c + 5
        if 1 <= c <= 4:
            return int.from_bytes(self.f.read(c), "little")
        n = -c
        return int.from_bytes(self.f.read(n), "little") - (1 << (8 * n))

    def obj(self):
        t = chr(self.byte())
        if t == "[":
            return [self.obj() for _ in range(self.fixnum())]
        if t == "i":
            return self.fixnum()
        if t == '"':
            return RStr(self.f.read(self.fixnum()))
        if t == "I":
            o = self.obj()
            o.ivars = [(self.obj(), self.obj()) for _ in range(self.fixnum())]
            return o
        if t == ":":
            s = self.f.read(self.fixnum()).decode()
            self.syms.append(s)
            return ("sym", s)
        if t == ";":
            return ("sym", self.syms[self.fixnum()])
        if t == "T":
            return True
        if t == "F":
            return False
        if t == "0":
            return None
        raise ValueError(f"unsupported marshal type {t!r} at {self.f.tell()}")


class Writer:
    def __init__(self):
        self.f = io.BytesIO()
        self.syms = {}

    def fixnum(self, n):
        w = self.f.write
        if n == 0:
            w(b"\x00")
        elif 0 < n < 123:
            w(bytes([n + 5]))
        elif -124 < n < 0:
            w(bytes([(n - 5) & 0xFF]))
        else:
            for size in range(1, 5):
                if (n >= 0 and n < 1 << (8 * size)) or (n < 0 and n >= -(1 << (8 * size))):
                    break
            w(bytes([size if n >= 0 else 256 - size]))
            w((n % (1 << (8 * size))).to_bytes(size, "little"))

    def obj(self, o):
        w = self.f.write
        if isinstance(o, bool):
            w(b"T" if o else b"F")
        elif o is None:
            w(b"0")
        elif isinstance(o, int):
            w(b"i")
            self.fixnum(o)
        elif isinstance(o, list):
            w(b"[")
            self.fixnum(len(o))
            for x in o:
                self.obj(x)
        elif isinstance(o, tuple) and o[0] == "sym":
            if o[1] in self.syms:
                w(b";")
                self.fixnum(self.syms[o[1]])
            else:
                self.syms[o[1]] = len(self.syms)
                w(b":")
                self.fixnum(len(o[1]))
                w(o[1].encode())
        elif isinstance(o, RStr):
            if o.ivars:
                w(b"I")
            w(b'"')
            self.fixnum(len(o.data))
            w(o.data)
            if o.ivars:
                self.fixnum(len(o.ivars))
                for k, v in o.ivars:
                    self.obj(k)
                    self.obj(v)
        else:
            raise TypeError(type(o))


def load(path=PATH):
    with open(path, "rb") as fh:
        b = fh.read()
    assert b[:2] == b"\x04\x08", "not a Ruby Marshal 4.8 file"
    return Reader(b[2:]).obj()


def dump(entries):
    w = Writer()
    w.obj(entries)
    return b"\x04\x08" + w.f.getvalue()


def save(entries, path=PATH):
    data = dump(entries)
    load_check = Reader(data[2:]).obj()  # make sure it parses back
    assert len(load_check) == len(entries)
    with open(path, "wb") as fh:
        fh.write(data)


def name_of(e):
    return e[1].text()


def code_of(e):
    return zlib.decompress(e[2].data).decode("utf-8")


def make_entry(entries, name, code):
    used = {e[0] for e in entries}
    sid = random.randint(10000000, 99999999)
    while sid in used:
        sid = random.randint(10000000, 99999999)
    return [sid, RStr(name.encode("utf-8"), [(("sym", "E"), True)]),
            RStr(zlib.compress(code.replace("\r\n", "\n").encode("utf-8")))]


def find(entries, name):
    for i, e in enumerate(entries):
        if name_of(e) == name:
            return i
    return None


def main(argv):
    if not argv:
        print(__doc__)
        return 1
    cmd = argv[0]
    entries = load()
    if cmd == "list":
        for i, e in enumerate(entries):
            print(f"{i:3d}  {e[0]:>9}  {name_of(e)}")
    elif cmd == "roundtrip":
        with open(PATH, "rb") as fh:
            orig = fh.read()
        print("identical" if dump(entries) == orig else "DIFFERENT")
    elif cmd == "extract":
        out = argv[1]
        os.makedirs(out, exist_ok=True)
        for i, e in enumerate(entries):
            safe = re.sub(r"[^\w\-]+", "_", name_of(e)).strip("_") or "blank"
            with open(os.path.join(out, f"{i:03d}_{safe}.rb"), "w", encoding="utf-8", newline="\n") as fh:
                fh.write(code_of(e))
        print(f"extracted {len(entries)} scripts to {out}")
    elif cmd == "show":
        i = find(entries, argv[1])
        print(code_of(entries[i]) if i is not None else "not found")
    elif cmd == "set":
        name, src = argv[1], argv[2]
        before = argv[argv.index("--before") + 1] if "--before" in argv else "▼ Main Process"
        with open(src, encoding="utf-8") as fh:
            code = fh.read()
        new = make_entry(entries, name, code)
        i = find(entries, name)
        if i is not None:
            new[0] = entries[i][0]
            entries[i] = new
            print(f"replaced '{name}' at index {i}")
        else:
            j = find(entries, before)
            if j is None:
                raise SystemExit(f"anchor '{before}' not found")
            entries.insert(j, new)
            print(f"inserted '{name}' at index {j}")
        save(entries)
    else:
        print(__doc__)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
