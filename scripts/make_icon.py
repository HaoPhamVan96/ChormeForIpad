"""Ve icon app Glide (1024x1024, RGB) bang Python thuan, khong can thu vien ngoai.
Chay: python scripts/make_icon.py Glide/Assets.xcassets/AppIcon.appiconset/icon-1024.png"""
import math, struct, sys, zlib

S = 1024
C = S / 2
A = (0xFF, 0x8A, 0x3D)   # cam sang (tren trai)
B = (0xE8, 0x3A, 0x5C)   # hong dao (duoi phai)
R_RING, HALF_W = 300.0, 34.0
GAP_A, GAP_B = math.radians(22), math.radians(72)


def seg_dist(px, py, ax, ay, bx, by):
    abx, aby = bx - ax, by - ay
    t = max(0.0, min(1.0, ((px - ax) * abx + (py - ay) * aby) / (abx * abx + aby * aby)))
    dx, dy = px - (ax + abx * t), py - (ay + aby * t)
    return math.hypot(dx, dy)


def tri_sdf(px, py, pts):
    d = min(seg_dist(px, py, *pts[i], *pts[(i + 1) % 3]) for i in range(3))
    inside = True
    sign = None
    for i in range(3):
        (x1, y1), (x2, y2) = pts[i], pts[(i + 1) % 3]
        cr = (x2 - x1) * (py - y1) - (y2 - y1) * (px - x1)
        s = cr >= 0
        if sign is None:
            sign = s
        elif s != sign:
            inside = False
    return -d if inside else d


# dau mui ten o cuoi cung tron (goc GAP_B), chi theo chieu kim dong ho
ex, ey = R_RING * math.cos(GAP_B), R_RING * math.sin(GAP_B)
tx, ty = math.sin(GAP_B), -math.cos(GAP_B)       # tiep tuyen cung chieu kim dong ho
nx, ny = math.cos(GAP_B), math.sin(GAP_B)        # phap tuyen huong ra ngoai
ARROW = [(ex + tx * 95, ey + ty * 95),
         (ex - tx * 20 + nx * 92, ey - ty * 20 + ny * 92),
         (ex - tx * 20 - nx * 92, ey - ty * 20 - ny * 92)]
PLAY = [(-62, 112), (-62, -112), (128, 0)]
END_A = (R_RING * math.cos(GAP_A), R_RING * math.sin(GAP_A))


def white_cov(x, y):
    # toa do y huong len, goc o tam
    r = math.hypot(x, y)
    ang = math.atan2(y, x) % (2 * math.pi)
    if GAP_A < ang < GAP_B:
        d_ring = math.hypot(x - END_A[0], y - END_A[1]) - HALF_W
        d_ring = min(d_ring, math.hypot(x - ex, y - ey) - HALF_W)
    else:
        d_ring = abs(r - R_RING) - HALF_W
    d = min(d_ring, tri_sdf(x, y, ARROW) - 6, tri_sdf(x, y, PLAY) - 14)
    return max(0.0, min(1.0, 0.5 - d))


rows = []
for py in range(S):
    row = bytearray([0])
    for px in range(S):
        t = (px + py) / (2 * S - 2)
        col = [A[i] + (B[i] - A[i]) * t for i in range(3)]
        # vung sang mem goc tren trai
        g = max(0.0, 1 - math.hypot(px - 260, py - 220) / 700) ** 2 * 0.22
        col = [c + (255 - c) * g for c in col]
        x, y = px + 0.5 - C, C - (py + 0.5)
        if -420 < x < 420 and -420 < y < 420:
            # bong do nhe phia duoi hinh trang
            sh = white_cov(x, y + 14) * 0.18
            col = [c * (1 - sh) for c in col]
            w = white_cov(x, y)
            col = [c + (255 - c) * w for c in col]
        row += bytes(int(max(0, min(255, round(c)))) for c in col)
    rows.append(bytes(row))


def chunk(tag, data):
    return struct.pack('>I', len(data)) + tag + data + struct.pack('>I', zlib.crc32(tag + data) & 0xffffffff)


png = b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', S, S, 8, 2, 0, 0, 0)) \
    + chunk(b'IDAT', zlib.compress(b''.join(rows), 9)) + chunk(b'IEND', b'')
out = sys.argv[1] if len(sys.argv) > 1 else 'icon-1024.png'
with open(out, 'wb') as f:
    f.write(png)
print('wrote', out, len(png), 'bytes')
