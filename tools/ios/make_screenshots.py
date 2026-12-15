#!/usr/bin/env python3
"""Build store/ios/screenshots/<locale>/<DISPLAY_TYPE>/*.png (10 each) for
asc_publish.py from in-repo designed/framed assets:
  en-US/ar-SA  fastlane/screenshots/<locale>/designed/NN.png
  es-MX        store/fastlane/screenshots/es-MX/NN_*.png
Sets: APP_IPHONE_67 (1290x2796) and APP_IPAD_PRO_3GEN_129 (2064x2752),
canvas-fitted. Output is generated in CI, not committed."""
import glob, os, re
from PIL import Image

SOURCES = {
    "en-US": "fastlane/screenshots/en-US/designed",
    "ar-SA": "fastlane/screenshots/ar-SA/designed",
    "es-MX": "store/fastlane/screenshots/es-MX",
}
SETS = {"APP_IPHONE_67": (1290, 2796), "APP_IPAD_PRO_3GEN_129": (2064, 2752)}

def canvas(src, size):
    w, h = size
    im = Image.open(src).convert("RGB")
    if im.size == size:
        return im
    scale = min(w / im.width, h / im.height)
    resized = im.resize((round(im.width * scale), round(im.height * scale)), Image.LANCZOS)
    out = Image.new("RGB", size, im.getpixel((0, 0)))
    out.paste(resized, ((w - resized.width) // 2, (h - resized.height) // 2))
    return out

def main():
    for locale, src_dir in SOURCES.items():
        files = [f for f in sorted(glob.glob(os.path.join(src_dir, "*.png")))
                 if re.match(r"\d\d", os.path.basename(f))][:10]
        if not files:
            print(locale, "no source screenshots in", src_dir, "skipped"); continue
        for display_type, size in SETS.items():
            dst = os.path.join("store/ios/screenshots", locale, display_type)
            os.makedirs(dst, exist_ok=True)
            for i, name in enumerate(files, 1):
                canvas(name, size).save(os.path.join(dst, f"{i:02d}.png"))
            print(locale, display_type, len(files), "screenshots from", src_dir)

if __name__ == "__main__":
    main()
