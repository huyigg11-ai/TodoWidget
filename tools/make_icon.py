#!/usr/bin/env python3
"""Generate AppIcon.icns for TodoWidget (Pillow, no external assets)."""
import os
import sys
from PIL import Image, ImageDraw, ImageFilter

S = 2048  # supersampled canvas
OUT = sys.argv[1] if len(sys.argv) > 1 else "Resources"
ACCENT = (120, 214, 184, 255)

def lerp(a, b, t):
    return tuple(int(round(a[i] * (1 - t) + b[i] * t)) for i in range(len(a)))

def main():
    # vertical gradient background with rounded corners
    top = (27, 61, 53, 255)
    bottom = (8, 17, 15, 255)
    grad = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    gd = ImageDraw.Draw(grad)
    for y in range(S):
        gd.line([(0, y), (S, y)], fill=lerp(top, bottom, y / (S - 1)))

    margin = int(S * 0.098)
    radius = int(S * 0.185)
    mask = Image.new("L", (S, S), 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle([margin, margin, S - margin, S - margin], radius=radius, fill=255)

    icon = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    icon.paste(grad, (0, 0), mask)

    # soft mint glow in upper right, clipped to the rounded square
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    gld = ImageDraw.Draw(glow)
    gld.ellipse([S * 0.52, S * 0.02, S * 1.12, S * 0.62], fill=(120, 214, 184, 70))
    glow = glow.filter(ImageFilter.GaussianBlur(S * 0.10))
    clipped = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    clipped.paste(glow, (0, 0), mask)
    icon = Image.alpha_composite(icon, clipped)

    draw = ImageDraw.Draw(icon, "RGBA")
    # subtle inner border
    draw.rounded_rectangle(
        [margin, margin, S - margin, S - margin],
        radius=radius,
        outline=(255, 255, 255, 26),
        width=max(2, S // 400),
    )

    # checklist rows
    rows = [
        (0.365, True, 0.80),
        (0.520, False, 0.62),
        (0.675, False, 0.46),
    ]
    cx = int(S * 0.315)
    circle_r = int(S * 0.066)
    bar_left = int(S * 0.435)
    bar_h = int(S * 0.058)
    for i, (yf, checked, bar_alpha) in enumerate(rows):
        cy = int(S * yf)
        cr = circle_r if i == 0 else int(circle_r * 0.86)
        if checked:
            draw.ellipse([cx - cr, cy - cr, cx + cr, cy + cr], fill=ACCENT)
            # check mark
            pts = [
                (cx - cr * 0.46, cy + cr * 0.02),
                (cx - cr * 0.12, cy + cr * 0.36),
                (cx + cr * 0.52, cy - cr * 0.34),
            ]
            draw.line(pts, fill=(10, 26, 22, 255), width=int(cr * 0.22), joint="curve")
            for px, py in pts:
                r = int(cr * 0.11)
                draw.ellipse([px - r, py - r, px + r, py + r], fill=(10, 26, 22, 255))
        else:
            w = max(3, int(cr * 0.16))
            draw.ellipse([cx - cr, cy - cr, cx + cr, cy + cr], outline=(255, 255, 255, 120), width=w)
        bar_right = int(S * (0.735 if i == 0 else (0.70 if i == 1 else 0.62)))
        bar_hh = bar_h if i == 0 else int(bar_h * 0.88)
        draw.rounded_rectangle(
            [bar_left, cy - bar_hh // 2, bar_right, cy + bar_hh // 2],
            radius=bar_hh // 2,
            fill=(255, 255, 255, int(255 * bar_alpha)),
        )

    # downsample to 1024 master
    master = icon.resize((1024, 1024), Image.LANCZOS)
    iconset = os.path.join(OUT, "AppIcon.iconset")
    os.makedirs(iconset, exist_ok=True)
    specs = [
        ("icon_16x16.png", 16), ("icon_16x16@2x.png", 32),
        ("icon_32x32.png", 32), ("icon_32x32@2x.png", 64),
        ("icon_128x128.png", 128), ("icon_128x128@2x.png", 256),
        ("icon_256x256.png", 256), ("icon_256x256@2x.png", 512),
        ("icon_512x512.png", 512), ("icon_512x512@2x.png", 1024),
    ]
    for name, size in specs:
        master.resize((size, size), Image.LANCZOS).save(os.path.join(iconset, name))
    master.save(os.path.join(OUT, "AppIcon-1024.png"))
    print("icon assets written to", iconset)

if __name__ == "__main__":
    main()
