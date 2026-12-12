#!/usr/bin/env python3
"""Build store/ios/screenshots/<locale>/<DISPLAY_TYPE>/*.png from the framed
in-repo assets: store/frames/apple/<lang> (APP_IPHONE_67, 1290x2796) and
store/frames/apple-ipad/<lang> (APP_IPAD_PRO_3GEN_129, 2064x2752), 10 each.
Run by ios_publish.yml before publishing; output is not committed, the
framed sources are (tool/make_store_images.py regenerates them)."""
import os
from PIL import Image

LOCALES = {  # ASC locale -> source lang
    "ar-SA": "ar",
    "en-US": "en",
    "tr": "tr",
}
SETS = {
    "APP_IPHONE_67": ("store/frames/apple", (1290, 2796)),
    "APP_IPAD_PRO_3GEN_129": ("store/frames/apple-ipad", (2064, 2752)),
}


def canvas(src, size):
    w, h = size
    im = Image.open(src).convert("RGB")
    if im.size == size:
        return im
    scale = min(w / im.width, h / im.height)
    resized = im.resize((round(im.width * scale), round(im.height * scale)),
                        Image.LANCZOS)
    out = Image.new("RGB", size, im.getpixel((0, 0)))
    out.paste(resized, ((w - resized.width) // 2, (h - resized.height) // 2))
    return out


def main():
    for locale, lang in LOCALES.items():
        for display_type, (base, size) in SETS.items():
            src_dir = os.path.join(base, lang)
            if not os.path.isdir(src_dir):
                print(locale, display_type, "no source screenshots, skipped")
                continue
            files = sorted(f for f in os.listdir(src_dir)
                           if f.lower().endswith(".png"))[:10]
            dst = os.path.join("store/ios/screenshots", locale, display_type)
            os.makedirs(dst, exist_ok=True)
            for i, name in enumerate(files, 1):
                canvas(os.path.join(src_dir, name), size).save(
                    os.path.join(dst, f"{i:02d}.png"))
            print(locale, display_type, len(files), "screenshots from", src_dir)


if __name__ == "__main__":
    main()
