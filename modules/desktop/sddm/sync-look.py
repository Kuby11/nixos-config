import configparser
import json
import os
import re
import shutil
import subprocess
import sys
from contextlib import contextmanager
from pathlib import Path
from tempfile import NamedTemporaryFile


def read_json(path):
    try:
        return json.loads(path.read_text())
    except (FileNotFoundError, json.JSONDecodeError):
        return {}


@contextmanager
def publish(path):
    with NamedTemporaryFile(dir=path.parent, suffix=path.suffix, delete=False) as temp:
        pending = Path(temp.name)
    try:
        yield pending
        pending.chmod(0o640)
        pending.replace(path)
    finally:
        pending.unlink(missing_ok=True)


def export_wallpaper(lock, cache, output):
    sources = [cache / "current_wallpaper.png"]
    if lock.get("backgroundMode") == "custom" and lock.get("customBackground"):
        sources.insert(0, Path(lock["customBackground"]))

    for source in sources:
        if not source.is_file():
            continue
        try:
            with publish(output) as pending:
                subprocess.run(
                    [
                        "ffmpeg", "-v", "error", "-nostdin", "-y", "-protocol_whitelist", "file",
                        "-i", str(source), "-map", "0:v:0", "-frames:v", "1", "-vf",
                        "scale=w='min(2560,iw)':h='min(1440,ih)':force_original_aspect_ratio=decrease",
                        "-q:v", "2", "-f", "image2", "-update", "1", str(pending),
                    ],
                    check=True,
                    timeout=15,
                )
                if pending.stat().st_size == 0:
                    raise ValueError("Wallpaper conversion produced no image")
            return True
        except (subprocess.CalledProcessError, subprocess.TimeoutExpired, ValueError):
            continue
    return output.is_file()


def find_font(family, command, *args):
    font_format = "%{family}\t%{file}\n"
    fonts = subprocess.check_output([command, "-f", font_format, "--", *args], text=True)
    for line in fonts.splitlines():
        names, _, filename = line.partition("\t")
        path = Path(filename)
        if family.casefold() in {name.strip().casefold() for name in names.split(",")} and path.is_file():
            return path
    return None


def export_font(family, bundled, output):
    if not isinstance(family, str) or not family.strip():
        return False
    family = family.strip()
    path = find_font(family, "fc-match", family)
    if path is None:
        # The selected bundled face may be missing from the user's Fontconfig cache.
        candidates = sorted([*bundled.glob("*.ttf"), *bundled.glob("*.otf")])
        if candidates:
            path = find_font(family, "fc-scan", *candidates)
    if path is None:
        return False
    with publish(output) as pending:
        shutil.copyfile(path, pending)
    return True


def main():
    settings_path, palette_path, wallpaper_cache, bundled_fonts, output = map(Path, sys.argv[1:])
    settings = read_json(settings_path)
    palette = read_json(palette_path)
    if not settings and not palette:
        return

    theme = settings.get("theme") or {}
    lock = settings.get("lockscreen") or {}
    mode = theme.get("mode")
    if mode not in ("dark", "light", "auto"):
        mode = "light" if palette.get("is_dark_mode") is False else "dark"
    blur = lock.get("wallpaperBlur", 50)
    blur = max(0, min(100, blur)) if isinstance(blur, (int, float)) else 50

    look = configparser.ConfigParser(interpolation=None)
    look["General"] = {
        "mode": mode,
        "blur": str(blur),
        "wallpaper": str(export_wallpaper(lock, wallpaper_cache, output / "wallpaper.jpg")).lower(),
        "font": str(export_font(theme.get("fontFamily"), bundled_fonts, output / "font.ttf")).lower(),
    }
    for scheme in ("dark", "light"):
        colors = {}
        for role, variants in (palette.get("colors") or {}).items():
            color = (variants.get(scheme) or {}).get("color")
            if isinstance(color, str) and re.fullmatch(r"#[0-9a-fA-F]{6}", color):
                colors[role] = color
        look[scheme] = colors

    with publish(output / "look.ini") as pending:
        with pending.open("w") as stream:
            look.write(stream)


if __name__ == "__main__":
    main()
