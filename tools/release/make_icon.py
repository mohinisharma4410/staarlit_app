"""The Starlit logo ("Wish": a shooting star whose trail draws a heart).

The master art is SVG, in assets/brand/:
    logo.svg              full-bleed app icon (iOS, stores)  -> icon.png 1024
    icon_background.svg   Android adaptive background         -> icon_background.png 1024
    icon_foreground.svg   Android adaptive foreground (safe zone) -> icon_foreground.png 1024
    icon_monochrome.svg   Android 13+ themed icon             -> icon_monochrome.png 1024
    logo_mark.svg         the mark alone, transparent         -> splash.png 768
    splash_android12.svg  Android 12+ splash icon             -> splash_android12.png 1152
    feature_graphic.svg   Play Store banner                   -> feature_graphic.png 1024x500

The PNGs are already exported. If you change an SVG, re-export it at the size
above (Figma, Inkscape, or `python tools/release/make_icon.py` with
`pip install playwright && playwright install chromium`), then run
    dart run flutter_launcher_icons
    dart run flutter_native_splash:create
In the app the same mark is drawn live by StarlitLogo (lib/shared/widgets/starlit_logo.dart).
"""
from __future__ import annotations

from pathlib import Path

BRAND = Path(__file__).resolve().parents[2] / "assets" / "brand"
JOBS = [
    ("logo.svg", "icon.png", 1024, 1024),
    ("icon_background.svg", "icon_background.png", 1024, 1024),
    ("icon_foreground.svg", "icon_foreground.png", 1024, 1024),
    ("icon_monochrome.svg", "icon_monochrome.png", 1024, 1024),
    ("logo_mark.svg", "splash.png", 768, 768),
    ("splash_android12.svg", "splash_android12.png", 1152, 1152),
    ("feature_graphic.svg", "feature_graphic.png", 1024, 500),
]


def main() -> None:
    from playwright.sync_api import sync_playwright

    with sync_playwright() as p:
        browser = p.chromium.launch()
        for src, dst, w, h in JOBS:
            svg = (BRAND / src).read_text()
            if src != "feature_graphic.svg":
                svg = svg.replace('width="100" height="100" viewBox', f'width="{w}" height="{h}" viewBox', 1)
            page = browser.new_page(viewport={"width": w, "height": h})
            # A page next to the SVG, so the banner's ../fonts/ paths resolve.
            tmp = BRAND / "_render.html"
            tmp.write_text(f'<html><body style="margin:0;background:transparent">{svg}</body></html>')
            page.goto(tmp.as_uri())
            page.wait_for_timeout(300)
            tmp.unlink()
            page.screenshot(path=str(BRAND / dst), omit_background=True, clip={"x": 0, "y": 0, "width": w, "height": h})
            page.close()
            print("wrote", dst)
        browser.close()


if __name__ == "__main__":
    main()
