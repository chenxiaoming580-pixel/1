#!/usr/bin/env python3
"""生成「火星boy成长日记」App 图标：深空背景 + 火星行星 + 高光与陨石坑。
纯程序化绘制，无外部素材依赖。输出 1024x1024 PNG。"""

import math, random
from PIL import Image, ImageDraw, ImageFilter

S = 1024
random.seed(42)  # 固定随机种子，保证每次生成一致

# ---- 背景：深空径向渐变（深灰 -> 近黑），呼应深灰主色调 ----
bg = Image.new("RGB", (S, S))
bgpx = bg.load()
cx, cy = S * 0.5, S * 0.42
for y in range(S):
    for x in range(S):
        d = math.hypot(x - cx, y - cy) / (S * 0.75)
        d = min(1.0, d)
        # 顶部偏暖深灰，向边缘渐黑
        r = int(28 * (1 - d) + 8 * d)
        g = int(26 * (1 - d) + 8 * d)
        b = int(30 * (1 - d) + 10 * d)
        bgpx[x, y] = (r, g, b)

img = bg.convert("RGBA")

# ---- 星星点缀 ----
star = ImageDraw.Draw(img)
for _ in range(180):
    sx, sy = random.randint(0, S - 1), random.randint(0, S - 1)
    if math.hypot(sx - cx, sy - cy) < S * 0.34:  # 不画在行星上
        continue
    a = random.randint(40, 200)
    rad = random.choice([1, 1, 1, 2])
    star.ellipse([sx - rad, sy - rad, sx + rad, sy + rad], fill=(255, 255, 255, a))

# ---- 火星行星本体（带光照的球体）----
PR = int(S * 0.30)            # 行星半径
pcx, pcy = int(S * 0.5), int(S * 0.46)
# 光源方向（左上）
lx, ly, lz = -0.5, -0.6, 0.62
ln = math.sqrt(lx*lx + ly*ly + lz*lz)
lx, ly, lz = lx/ln, ly/ln, lz/ln

# 火星色板（火星橙 #EF4444 系到深锈红）
def mars_color(shade):
    # shade in [0,1]: 1=受光最亮, 0=暗部
    base = [
        (0x2a, 0x0e, 0x0a),   # 暗部 深锈
        (0x8a, 0x2e, 0x1c),   # 中暗
        (0xc4, 0x46, 0x2c),   # 中
        (0xEF, 0x44, 0x44),   # 高光区（强调火星橙 #EF4444）
        (0xff, 0x9d, 0x76),   # 最亮边缘高光
    ]
    pos = shade * (len(base) - 1)
    i = int(math.floor(pos))
    i = max(0, min(len(base) - 2, i))
    t = pos - i
    c0, c1 = base[i], base[i + 1]
    return tuple(int(c0[k] + (c1[k] - c0[k]) * t) for k in range(3))

planet = Image.new("RGBA", (S, S), (0, 0, 0, 0))
ppx = planet.load()

# 简单的程序化「地表」噪声（叠加几层正弦），制造明暗纹理与极冠
def surface_noise(nx, ny, nz):
    v = 0.0
    v += 0.5 * math.sin(nx * 6.0 + 1.3) * math.cos(ny * 5.0)
    v += 0.3 * math.sin(ny * 11.0 + nz * 4.0)
    v += 0.2 * math.cos(nx * 17.0 + ny * 13.0)
    return v  # 约 [-1,1]

for y in range(pcy - PR - 2, pcy + PR + 2):
    for x in range(pcx - PR - 2, pcx + PR + 2):
        dx = (x - pcx) / PR
        dy = (y - pcy) / PR
        r2 = dx*dx + dy*dy
        if r2 > 1.0:
            continue
        nz = math.sqrt(max(0.0, 1.0 - r2))  # 球面法线 z
        nx, ny = dx, dy
        # 漫反射光照
        diff = max(0.0, nx*lx + ny*ly + nz*lz)
        # 地表纹理调制
        tex = surface_noise(nx, ny, nz)
        shade = 0.18 + 0.82 * diff
        shade += 0.10 * tex
        # 北极冠（顶部）泛白
        polar = max(0.0, (ny * -1) - 0.72) * 3.0
        shade = max(0.0, min(1.0, shade))
        cr, cg, cb = mars_color(shade)
        if polar > 0:
            mix = min(1.0, polar) * (0.4 + 0.4 * diff)
            cr = int(cr + (235 - cr) * mix)
            cg = int(cg + (235 - cg) * mix)
            cb = int(cb + (230 - cb) * mix)
        # 边缘大气辉光（terminator 柔化）
        edge = 1.0 - r2
        a = 255
        ppx[x, y] = (cr, cg, cb, a)

# ---- 陨石坑：在受光面随机点几个，增加质感 ----
crater = ImageDraw.Draw(planet)
for _ in range(14):
    ang = random.uniform(0, 2*math.pi)
    rr = random.uniform(0.1, 0.82)
    cdx, cdy = math.cos(ang)*rr, math.sin(ang)*rr
    if cdx*cdx + cdy*cdy > 0.82:
        continue
    csz = random.uniform(0.04, 0.11) * PR
    ox = pcx + cdx * PR
    oy = pcy + cdy * PR
    # 暗坑 + 受光侧亮边
    crater.ellipse([ox-csz, oy-csz, ox+csz, oy+csz], fill=(60, 24, 16, 70))
    crater.ellipse([ox-csz*0.7, oy-csz*0.7, ox+csz*0.3, oy+csz*0.3],
                   outline=(255, 170, 130, 60), width=max(1, int(csz*0.18)))

planet = planet.filter(ImageFilter.GaussianBlur(0.6))

# ---- 行星外大气辉光 ----
glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
gd = ImageDraw.Draw(glow)
gd.ellipse([pcx-PR*1.18, pcy-PR*1.18, pcx+PR*1.18, pcy+PR*1.18],
           fill=(0xEF, 0x53, 0x3a, 90))
glow = glow.filter(ImageFilter.GaussianBlur(46))

img = Image.alpha_composite(img, glow)
img = Image.alpha_composite(img, planet)

# ---- 小卫星（火卫，呼应 boy 的成长「环绕」意象）----
moon = ImageDraw.Draw(img)
mxr = int(S*0.78); myr = int(S*0.26); mrad = int(S*0.028)
moon.ellipse([mxr-mrad, myr-mrad, mxr+mrad, myr+mrad], fill=(120, 110, 110, 255))
moon.ellipse([mxr-mrad, myr-mrad, mxr+mrad*0.2, myr+mrad*0.2], fill=(170, 160, 158, 255))

img = img.convert("RGB")
out = "MarsBoyDiary/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"
img.save(out, "PNG")
print("saved", out, img.size)
