"""PDF and PNG comparison helpers for the test runner (standard library only)."""
import re
import struct
import zlib
from pathlib import Path


def pdf_content_streams(path):
    """Decompressed page content streams of a Typst PDF, in file order."""
    data = Path(path).read_bytes()
    out = []
    for m in re.finditer(rb"<<(.*?)>>\s*stream\r?\n", data, re.S):
        start = m.end()
        raw = data[start:data.index(b"endstream", start)].rstrip(b"\r\n")
        try:
            body = zlib.decompress(raw) if b"FlateDecode" in m.group(1) else raw
        except zlib.error:
            continue
        if b"BT" in body or b" re" in body or b" l\n" in body:
            out.append(body)
    return out


def png_pixels(path):
    """(width, height, rows) of an 8-bit PNG, rows unfiltered."""
    data = Path(path).read_bytes()
    pos, idat = 8, b""
    width = height = colour = 0
    while pos < len(data):
        n = struct.unpack(">I", data[pos:pos + 4])[0]
        kind, chunk = data[pos + 4:pos + 8], data[pos + 8:pos + 8 + n]
        if kind == b"IHDR":
            width, height, depth, colour = struct.unpack(">IIBB", chunk[:10])
            assert depth == 8, "only 8-bit PNGs are supported"
        elif kind == b"IDAT":
            idat += chunk
        pos += 12 + n
    raw = zlib.decompress(idat)
    bpp = {0: 1, 2: 3, 4: 2, 6: 4}[colour]
    stride = width * bpp
    rows, prev, pos = [], bytearray(stride), 0
    for _ in range(height):
        kind, line = raw[pos], bytearray(raw[pos + 1:pos + 1 + stride])
        pos += 1 + stride
        for x in range(stride):
            a = line[x - bpp] if x >= bpp else 0
            b = prev[x]
            c = prev[x - bpp] if x >= bpp else 0
            if kind == 1:
                line[x] = (line[x] + a) & 255
            elif kind == 2:
                line[x] = (line[x] + b) & 255
            elif kind == 3:
                line[x] = (line[x] + (a + b) // 2) & 255
            elif kind == 4:
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                line[x] = (line[x] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        rows.append(bytes(line))
        prev = line
    return width, height, rows


def png_difference(a, b):
    """Largest channel difference between two PNGs, or None if sizes differ."""
    wa, ha, ra = png_pixels(a)
    wb, hb, rb = png_pixels(b)
    if (wa, ha) != (wb, hb):
        return None
    return max((max(abs(x - y) for x, y in zip(p, q)) for p, q in zip(ra, rb) if p != q), default=0)


def pdf_pages(path):
    """(MediaBox, decompressed content) of each page of a Typst PDF, in page order."""
    data = Path(path).read_bytes()

    def obj(n):
        m = re.search(rb"(?<!\d)%d 0 obj\s*<<" % n, data)
        return m.end() - 2

    def dictionary(n):
        start, depth, i = obj(n), 0, obj(n)
        while True:
            if data.startswith(b"<<", i):
                depth, i = depth + 1, i + 2
            elif data.startswith(b">>", i):
                depth, i = depth - 1, i + 2
                if depth == 0:
                    return data[start:i], i
            else:
                i += 1

    def stream(n):
        d, end = dictionary(n)
        m = re.search(rb"/Length\s+(\d+)(\s+0\s+R)?", d)
        length = int(m.group(1))
        if m.group(2):
            length = int(re.search(rb"(?<!\d)%d 0 obj\s*(\d+)" % length, data).group(1))
        start = re.compile(rb"\s*stream\r?\n").match(data, end).end()
        raw = data[start:start + length]
        return zlib.decompress(raw) if b"FlateDecode" in d else raw

    root = re.search(rb"/Type\s*/Pages\b.*?/Kids\s*\[(.*?)\]", data, re.S)
    pages = []
    for k in re.findall(rb"(\d+) 0 R", root.group(1)):
        d, _ = dictionary(int(k))
        box = re.search(rb"/MediaBox\s*\[(.*?)\]", d).group(1)
        refs = re.search(rb"/Contents\s*(\[.*?\]|\d+ 0 R)", d).group(1)
        pages.append((box, b"".join(stream(int(c)) for c in re.findall(rb"(\d+) 0 R", refs))))
    return pages
