#!/usr/bin/env python3
"""
MenuBarAssistant Icon Generator
Design: Gradient background + bold white checkmark (todo semantic)
"""

import numpy as np
from PIL import Image, ImageDraw
import os

ICON_DIR = "MenuBarAssistant/Resources/Assets.xcassets/AppIcon.appiconset"
SIZES = [16, 32, 64, 128, 256, 512, 1024]


def lerp_color(c1, c2, t):
    return tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3))


def create_icon(size):
    s = size

    # ── 1. Gradient background (top-left purple → bottom-right blue) ──
    top_left  = (109, 40, 217)
    top_right = (79,  70, 229)
    bot_left  = (37,  99, 235)
    bot_right = (14, 165, 233)

    arr = np.zeros((s, s, 4), dtype=np.uint8)
    for y in range(s):
        ty = y / (s - 1)
        for x in range(s):
            tx = x / (s - 1)
            top   = lerp_color(top_left,  top_right, tx)
            bot   = lerp_color(bot_left,  bot_right, tx)
            color = lerp_color(top, bot, ty)
            arr[y, x] = (*color, 255)

    img = Image.fromarray(arr, 'RGBA')

    # ── 2. macOS rounded rect mask (~22% corner radius) ──
    corner_r = int(s * 0.225)
    mask = Image.new('L', (s, s), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, s - 1, s - 1],
                                           radius=corner_r, fill=255)
    result = Image.new('RGBA', (s, s), (0, 0, 0, 0))
    result.paste(img, mask=mask)

    draw = ImageDraw.Draw(result)

    # ── 3. Bold white checkmark ──
    # Three points: left tip, corner (bottom), right tip (top)
    # Centered and scaled to ~55% of icon width
    cx, cy = s * 0.50, s * 0.52
    w = s * 0.27          # half-width of checkmark

    p1 = (cx - w,         cy)           # left  (mid-height)
    p2 = (cx - w * 0.12,  cy + w * 0.72)  # bottom corner
    p3 = (cx + w,         cy - w * 0.80)  # right top

    lw = max(1, int(s * 0.095))        # line width scales with icon

    draw.line([p1, p2, p3], fill=(255, 255, 255, 255), width=lw,
              joint="curve")

    return result


def main():
    os.makedirs(ICON_DIR, exist_ok=True)
    for size in SIZES:
        icon = create_icon(size)
        path = os.path.join(ICON_DIR, f"AppIcon_{size}.png")
        icon.save(path, "PNG")
        print(f"  Saved {size}x{size} → {path}")
    print("\nDone!")


if __name__ == "__main__":
    main()
