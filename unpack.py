"""Decode the pinned LZ91 stream into a private, unrelocated DOS load image."""
import hashlib
import json
from pathlib import Path
import struct
import sys


def decode(data):
    if data[:2] != b'MZ' or data[28:32] != b'LZ91':
        raise ValueError("Expected MZ / LZ91")
    header = struct.unpack_from('<14H', data)
    stub = 16 * (header[4] + header[11])
    ip, cs, sp, ss, paragraphs = struct.unpack_from('<5H', data, stub)
    pos = stub - paragraphs * 16
    out = bytearray()

    def take(count):
        nonlocal pos
        start = pos
        pos += count
        if start < 32 or pos > stub:
            raise ValueError("Invalid compressed range")
        return int.from_bytes(data[start:pos], 'little')

    word, left = take(2), 16

    def bit():
        nonlocal word, left
        b = word & 1
        word >>= 1
        left -= 1
        if left == 0:
            word, left = take(2), 16
        return b

    while len(out) < 1048576:
        if bit():
            out.append(take(1))
            continue
        if bit():
            lo, hi = take(1), take(1)
            offset = lo + ((hi & 248) << 5) - 8192
            length = (hi & 7) + 2
            if length == 2:
                extra = take(1)
                if extra == 0:
                    return bytes(out), f'{cs:04X}:{ip:04X}', f'{ss:04X}:{sp:04X}'
                if extra == 1:
                    continue
                length = extra + 1
        else:
            length = 2 + bit() * 2 + bit()
            offset = take(1) - 256
        if -offset > len(out):
            raise ValueError("Invalid back-reference")
        for _ in range(length):
            out.append(out[offset])
    raise ValueError("Image too large")


def measure(data):
    image, entry, stack = decode(data)
    return image, dict(size=len(data), sha256=hashlib.sha256(data).hexdigest(),
                       image_size=len(image), image_sha256=hashlib.sha256(image).hexdigest(),
                       entry=entry, stack=stack)


if __name__ == '__main__':
    expected = json.loads(Path(__file__).with_name('target.json').read_text())
    data = Path(sys.argv[1]).read_bytes()
    if hashlib.sha256(data).hexdigest() != expected['sha256']:
        raise SystemExit('Wrong build. Check target.json.')
    image, report = measure(data)
    if report != expected:
        raise SystemExit('Unexpected image or register state')
    print(json.dumps(report, indent=2))
    if len(sys.argv) > 2:
        with open(sys.argv[2], 'xb') as dest:
            dest.write(image)
