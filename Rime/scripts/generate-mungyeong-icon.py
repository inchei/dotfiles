#!/usr/bin/env python3
# /// script
# dependencies = ["pillow>=11,<14"]
# ///
"""Build the Korean scheme icon using Kagiroi's frame and ICO sizes.

Run with: uv run Rime/scripts/generate-mungyeong-icon.py
Pass --font PATH to choose a different Hangul-capable bold font.
"""

import argparse
from io import BytesIO
from pathlib import Path
import struct

from PIL import Image, ImageDraw, ImageFont


SIZES = (256, 64, 48, 32, 24, 16)
RIME = Path(__file__).resolve().parent.parent


def font_path(user_font):
    if user_font:
        return user_font
    for path in (
        Path("/mnt/c/Windows/Fonts/malgunbd.ttf"),
        Path("C:/Windows/Fonts/malgunbd.ttf"),
        Path("/usr/share/fonts/truetype/nanum/NanumGothicBold.ttf"),
    ):
        if path.is_file():
            return path
    raise SystemExit("No Hangul bold font found; specify one with --font PATH")


def icon_image(ico, size, font_file):
    # Preserve each original frame, including the hand-tuned small sizes.
    frame = ico.ico.getimage((size, size)).convert("RGBA")
    # At 16px the frame is only one pixel wide: keep both its right and
    # bottom edges intact (Pillow rectangles include their end coordinates).
    inset = round(size * 0.14)
    opening = (inset, inset, size - inset - 1, size - inset - 1)
    ImageDraw.Draw(frame).rectangle(opening, fill="white")

    # Rasterize the glyph independently at each size (rather than scaling a
    # 256px raster), with oversampling for clean curves at tray-icon sizes.
    scale = 4
    canvas = Image.new("L", (size * scale, size * scale), 0)
    draw = ImageDraw.Draw(canvas)
    font = ImageFont.truetype(str(font_file), round(size * 175 / 256 * scale))
    bounds = draw.textbbox((0, 0), "한", font=font)
    x = (size * scale - (bounds[2] - bounds[0])) / 2 - bounds[0]
    y = (size * scale - (bounds[3] - bounds[1])) / 2 - bounds[1]
    draw.text((round(x), round(y)), "한", font=font, fill=255)
    mask = canvas.resize((size, size), Image.Resampling.LANCZOS)
    frame.paste((69, 69, 69, 255), (0, 0), mask)
    return frame


def bmp_icon_data(image):
    """Encode a 32-bit ICO DIB (XOR BGRA pixels + transparent AND mask)."""
    width, height = image.size
    header = struct.pack("<IiiHHIIiiII", 40, width, height * 2, 1, 32,
                         0, width * height * 4, 0, 0, 0, 0)
    rgba = image.convert("RGBA")
    xor = b"".join(
        b"".join(bytes((b, g, r, a)) for r, g, b, a in
                 (rgba.getpixel((x, y)) for x in range(width)))
        for y in range(height - 1, -1, -1)
    )
    and_mask = bytes(((width + 31) // 32) * 4 * height)
    return header + xor + and_mask


def build_icon(source, output, font_file):
    with Image.open(source) as reference:
        if not set((size, size) for size in SIZES) <= reference.info["sizes"]:
            raise SystemExit(f"{source} does not contain all required sizes")
        images = [icon_image(reference, size, font_file) for size in SIZES]

    data = []
    for size, image in zip(SIZES, images):
        if size == 256:
            stream = BytesIO()
            image.save(stream, format="PNG")
            data.append(stream.getvalue())
        else:
            data.append(bmp_icon_data(image))

    offset = 6 + 16 * len(data)
    with output.open("wb") as ico:
        ico.write(struct.pack("<HHH", 0, 1, len(data)))
        for size, blob in zip(SIZES, data):
            ico.write(struct.pack("<BBBBHHII", size % 256, size % 256,
                                  0, 0, 1, 32, len(blob), offset))
            offset += len(blob)
        for blob in data:
            ico.write(blob)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--font", type=Path, help="bold font containing Hangul")
    args = parser.parse_args()
    font = font_path(args.font)
    if not font.is_file():
        parser.error(f"font not found: {font}")
    build_icon(RIME / "kagiroi.ico", RIME / "mungyeong.ico", font)


if __name__ == "__main__":
    main()
