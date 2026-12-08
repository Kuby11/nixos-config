import configparser
import json
import os
import re
import subprocess
import sys
from collections.abc import Iterator, Sequence
from pathlib import Path
from tempfile import NamedTemporaryFile
from typing import cast
from xml.sax.saxutils import escape


def write(path: Path, contents: str) -> None:
    if path.exists() and path.read_text() == contents:
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    with NamedTemporaryFile(mode="w", dir=path.parent, delete=False) as pending:
        _ = pending.write(contents)
        if path.exists():
            os.chmod(pending.name, path.stat().st_mode & 0o777)
    _ = Path(pending.name).replace(path)


def read(path: Path, fallback: str = "") -> str:
    return path.read_text() if path.is_file() else fallback


def json_object(value: object) -> dict[str, object] | None:
    # JSON object keys are strings, including those in nested objects.
    return cast(dict[str, object], value) if isinstance(value, dict) else None


def font_faces(command: Sequence[str | Path], family: str) -> Iterator[tuple[Path, str]]:
    result = subprocess.run(
        [command[0], "--format", "%{file}\t%{family}\t%{style[0]}\n", *command[1:]],
        capture_output=True,
        text=True,
        check=True,
    )
    for line in result.stdout.splitlines():
        file, names, style = line.split("\t", 2)
        if family.casefold() in {name.strip().casefold() for name in names.split(",")}:
            yield Path(file), style.casefold()


def register_font(family: str, bundled: Path, data_home: Path) -> Path | None:
    faces = list(font_faces(["fc-list"], family))
    if not faces and bundled.is_dir():
        assets = sorted(path for path in bundled.iterdir() if path.suffix.lower() in (".ttf", ".otf"))
        if assets:
            faces = list(font_faces(["fc-scan", "--", *assets], family))
        if faces:
            directory = data_home / "fonts/serpantinum"
            directory.mkdir(parents=True, exist_ok=True)
            for source in {path for path, _ in faces}:
                link = directory / source.name
                if link.is_symlink() and not link.exists():
                    link.unlink()
                if not link.exists():
                    link.symlink_to(source)
            _ = subprocess.run(["fc-cache", str(directory)], check=True)
            faces = [(directory / source.name, style) for source, style in faces]

    supported = [(path, style) for path, style in faces if path.suffix.lower() in (".ttf", ".otf")]
    regular = {"regular", "book", "roman", "normal"}
    best_face = min(supported, key=lambda face: (face[1] not in regular, face[0]), default=None)
    return best_face[0] if best_face is not None else None


def add_import(path: Path, name: str) -> None:
    import_line = f'@import url("{name}");'
    contents = read(path)
    if import_line in contents.splitlines():
        return
    charset = re.match(r'\A@charset "[^"]+";\r?\n', contents)
    offset = charset.end() if charset else 0
    write(path, contents[:offset] + import_line + "\n" + contents[offset:])


def apply_zen(root: Path, family: str) -> None:
    profiles = configparser.ConfigParser(interpolation=None)
    _ = profiles.read(root / "profiles.ini")
    for section in profiles:
        if not section.startswith("Profile"):
            continue
        profile = profiles[section]
        profile_path = profile.get("Path")
        if not profile_path:
            continue
        directory = Path(profile_path)
        if profile.get("IsRelative") == "1":
            directory = root / directory
        if not directory.is_dir():
            continue

        family_json = json.dumps(family, ensure_ascii=False)
        begin = "// >>> Serpantinum font >>>"
        end = "// <<< Serpantinum font <<<"
        font_preferences = ['user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);']
        for group in ("x-western", "x-unicode", "x-cyrillic", "x-geor"):
            font_preferences.append(f'user_pref("font.default.{group}", "sans-serif");')
            font_preferences.append(f'user_pref("font.name.sans-serif.{group}", {family_json});')
        preferences = "\n".join([begin, *font_preferences, end, ""])
        user_js = directory / "user.js"
        contents = read(user_js)
        block = re.compile(rf"^{re.escape(begin)}\n.*?^{re.escape(end)}\n?", re.M | re.S)
        if block.search(contents):
            contents = block.sub(lambda _: preferences, contents, count=1)
        else:
            contents = contents + ("\n" if contents and not contents.endswith("\n") else "") + preferences
        write(user_js, contents)

        chrome = directory / "chrome"
        write(chrome / "serpantinum-font.css", f"""
:root, #navigator-toolbox, #urlbar, menupopup {{
    font-family: {family_json}, sans-serif !important;
}}
""".lstrip())
        add_import(chrome / "userChrome.css", "serpantinum-font.css")


def main() -> None:
    settings_path, config_home, data_home, bundled = map(Path, sys.argv[1:])
    if not settings_path.is_file():
        return
    settings = json_object(cast(object, json.loads(settings_path.read_text())))
    theme = json_object(settings.get("theme")) if settings is not None else None
    if theme is None:
        return
    family = theme.get("fontFamily")
    if not isinstance(family, str) or not family.strip() or any(ord(char) < 32 for char in family):
        return
    family = family.strip()
    font_file = register_font(family, bundled, data_home)
    if font_file is None:
        return

    managed = config_home / "ski/managed.json"
    ski = json_object(cast(object, json.loads(read(managed, "{}"))))
    if ski is None:
        return
    ski["font"] = str(font_file)
    write(managed, json.dumps(ski, ensure_ascii=False, separators=(",", ":")) + "\n")

    gtk = config_home / "gtk-4.0"
    write(gtk / "serpantinum-media-font.css",
          f"window.media-viewer {{ font-family: {json.dumps(family, ensure_ascii=False)}, sans-serif; }}\n")
    add_import(gtk / "gtk.css", "serpantinum-media-font.css")

    write(config_home / "fontconfig/conf.d/99-serpantinum-vlc-font.conf", f"""\
<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
<fontconfig>
  <match target="pattern">
    <test name="prgname" compare="contains"><string>vlc</string></test>
    <test name="family" qual="any" compare="eq"><string>sans-serif</string></test>
    <edit name="family" mode="prepend" binding="strong"><string>{escape(family)}</string></edit>
  </match>
</fontconfig>
""")

    apply_zen(config_home / "zen", family)


if __name__ == "__main__":
    main()
