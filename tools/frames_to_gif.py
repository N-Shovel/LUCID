"""Turn the raw frames from tools/fight_capture.gd into an animated GIF.

    python tools/frames_to_gif.py <clip>.rgb <clip>.gif [width height fps]

The .rgb file is frames of width x height RGB bytes, back to back (480x270 at
10 fps by default). Standard library only: a fixed 6x7x6 color palette and a
plain LZW encoder, so no image library has to be installed.
"""
import struct
import sys

LEVELS = (6, 7, 6)


def palette():
    colors = []
    for r in range(LEVELS[0]):
        for g in range(LEVELS[1]):
            for b in range(LEVELS[2]):
                colors.append((r * 255 // (LEVELS[0] - 1), g * 255 // (LEVELS[1] - 1), b * 255 // (LEVELS[2] - 1)))
    colors += [(0, 0, 0)] * (256 - len(colors))
    return colors


def quantize(frame):
    # Each channel to its nearest level (a lookup table per channel).
    tables = [[round(v * (n - 1) / 255) for v in range(256)] for n in LEVELS]
    tr, tg, tb = tables
    return bytes(tr[frame[i]] * 42 + tg[frame[i + 1]] * 6 + tb[frame[i + 2]] for i in range(0, len(frame), 3))


def lzw(indices, min_code=8):
    """GIF-flavoured LZW: variable code width, clear code when the table is full."""
    clear, end = 1 << min_code, (1 << min_code) + 1
    out = bytearray()
    bits = 0
    nbits = 0
    width = min_code + 1

    def emit(code):
        nonlocal bits, nbits
        bits |= code << nbits
        nbits += width
        while nbits >= 8:
            out.append(bits & 0xFF)
            bits >>= 8
            nbits -= 8

    table = {bytes([i]): i for i in range(clear)}
    next_code = end + 1
    emit(clear)
    word = b""
    for value in indices:
        candidate = word + bytes([value])
        if candidate in table:
            word = candidate
            continue
        emit(table[word])
        if next_code < 4096:
            table[candidate] = next_code
            next_code += 1
            if next_code > (1 << width) and width < 12:
                width += 1
        else:
            emit(clear)
            table = {bytes([i]): i for i in range(clear)}
            next_code = end + 1
            width = min_code + 1
        word = bytes([value])
    if word:
        emit(table[word])
    emit(end)
    if nbits:
        out.append(bits & 0xFF)
    return bytes(out)


def main():
    source, target = sys.argv[1], sys.argv[2]
    width = int(sys.argv[3]) if len(sys.argv) > 3 else 480
    height = int(sys.argv[4]) if len(sys.argv) > 4 else 270
    fps = int(sys.argv[5]) if len(sys.argv) > 5 else 10
    data = open(source, "rb").read()
    size = width * height * 3
    gif = bytearray(b"GIF89a" + struct.pack("<HHBBB", width, height, 0xF7, 0, 0))
    for color in palette():
        gif += bytes(color)
    gif += b"\x21\xFF\x0BNETSCAPE2.0\x03\x01\x00\x00\x00"  # loop forever
    delay = round(100 / fps)
    for start in range(0, len(data) - size + 1, size):
        indices = quantize(data[start:start + size])
        gif += b"\x21\xF9\x04\x00" + struct.pack("<H", delay) + b"\x00\x00"
        gif += b"\x2C" + struct.pack("<HHHHB", 0, 0, width, height, 0) + b"\x08"
        packed = lzw(indices)
        for i in range(0, len(packed), 255):
            chunk = packed[i:i + 255]
            gif += bytes([len(chunk)]) + chunk
        gif += b"\x00"
    gif += b"\x3B"
    open(target, "wb").write(gif)
    print("wrote", target, len(data) // size, "frames")


if __name__ == "__main__":
    main()
