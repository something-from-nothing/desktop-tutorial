# Draws the FC26 Trainer icon: a football on a green badge (original art).
import sys, math
from PIL import Image, ImageDraw
def draw(n):
    im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([0, 0, n - 1, n - 1], radius=n // 5, fill=(18, 40, 70, 255))
    d.ellipse([n * .08, n * .08, n * .92, n * .92], fill=(46, 140, 64, 255))
    c = n / 2; r = n * .3
    d.ellipse([c - r, c - r, c + r, c + r], fill=(250, 250, 250, 255), outline=(20, 20, 20, 255), width=max(1, n // 64))
    pts = [(c + r * .45 * math.cos(a * 2 * math.pi / 5 - math.pi / 2), c + r * .45 * math.sin(a * 2 * math.pi / 5 - math.pi / 2)) for a in range(5)]
    d.polygon(pts, fill=(25, 25, 25, 255))
    for a in range(5):
        ang = a * 2 * math.pi / 5 - math.pi / 2
        x1, y1 = c + r * .45 * math.cos(ang), c + r * .45 * math.sin(ang)
        x2, y2 = c + r * .98 * math.cos(ang), c + r * .98 * math.sin(ang)
        d.line([x1, y1, x2, y2], fill=(25, 25, 25, 255), width=max(1, n // 48))
    return im
big = draw(256)
big.save(sys.argv[1])
big.save(sys.argv[2], sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
