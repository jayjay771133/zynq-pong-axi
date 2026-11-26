"""ppm2png.py : TB가 만든 PPM(P3) 파일을 PNG로 변환 (외부 패키지 없음)
사용법 : python PY/ppm2png.py build/sim/tb_video/frame_game.ppm
"""
import struct, sys, zlib

def ppm_to_png(src, dst):
    tok = open(src).read().split()
    assert tok[0] == "P3"
    w, h = int(tok[1]), int(tok[2])
    vals = list(map(int, tok[4:4 + w * h * 3]))
    raw = b"".join(b"\x00" + bytes(vals[y * w * 3:(y + 1) * w * 3]) for y in range(h))
    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    png = (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
           + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))
    open(dst, "wb").write(png)

if __name__ == "__main__":
    for src in sys.argv[1:]:
        dst = src.rsplit(".", 1)[0] + ".png"
        ppm_to_png(src, dst)
        print(f"{src} -> {dst}")
