import configparser
import io
import json
import re
import sys
from pathlib import Path
from tempfile import NamedTemporaryFile
from typing import cast


# KvArc uses neutral shades for surfaces, outlines, and foregrounds.
# Keep their relative contrast while mapping them onto Matugen's surface roles.
DARK_SHADES = (
    (0, "shadow"),
    (18, "surface"),
    (38, "surface_container_low"),
    (60, "surface_container"),
    (75, "surface_container_high"),
    (93, "surface_container_highest"),
    (150, "outline"),
    (190, "on_surface_variant"),
    (255, "on_surface"),
)
LIGHT_SHADES = (
    (0, "on_surface"),
    (85, "on_surface_variant"),
    (160, "outline"),
    (197, "outline_variant"),
    (215, "surface_container_highest"),
    (232, "surface_container_high"),
    (245, "surface_container"),
    (255, "surface_container_lowest"),
)
PAINT = re.compile(r'((?:\bfill|\bstroke|\bstop-color)(?:="|:\s*))#([\da-f]{6}|[\da-f]{3})\b', re.I)


def rgb(hexadecimal: str) -> tuple[int, int, int]:
    if len(hexadecimal) == 3:
        hexadecimal = "".join(digit * 2 for digit in hexadecimal)
    return int(hexadecimal[:2], 16), int(hexadecimal[2:4], 16), int(hexadecimal[4:6], 16)


def svg_color(hexadecimal: str, colors: dict[str, str], light: bool) -> str:
    red, green, blue = rgb(hexadecimal)
    if max(red, green, blue) - min(red, green, blue) > 64:
        return colors["error"] if red - max(green, blue) > 64 else colors["primary"]

    shade = (red + green + blue) / 3
    stops = LIGHT_SHADES if light else DARK_SHADES
    for (start, low), (end, high) in zip(stops, stops[1:], strict=False):
        if shade <= end:
            fraction = (shade - start) / (end - start)
            channels = zip(rgb(colors[low][1:]), rgb(colors[high][1:]), strict=True)
            return "#" + "".join(f"{round(a + (b - a) * fraction):02x}" for a, b in channels)
    return colors[stops[-1][1]]


def read(path: Path) -> str:
    return path.read_text() if path.is_file() else ""


def write(path: Path, text: str) -> None:
    if read(path) == text:
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    with NamedTemporaryFile(mode="w", dir=path.parent, delete=False) as pending:
        _ = pending.write(text)
        temporary = Path(pending.name)
    try:
        if path.is_file():
            temporary.chmod(path.stat().st_mode & 0o777)
        _ = temporary.replace(path)
    finally:
        temporary.unlink(missing_ok=True)


def select_style(path: Path) -> None:
    # Qtct and Serpantinum also write here. Keep their palette and UI preferences.
    original = read(path)
    appearance = re.search(r"^\[Appearance\][ \t]*\n", original, re.M)
    if appearance is None:
        prefix = original.rstrip("\n") + "\n\n" if original else ""
        write(path, prefix + "[Appearance]\nstyle=kvantum\n")
        return
    start = appearance.end()
    remaining = original[start:]
    next_section = re.search(r"^\[", remaining, re.M)
    end = next_section.start() if next_section else len(remaining)
    preferences = re.sub(r"^[ \t]*style[ \t]*=.*(?:\n|$)", "", remaining[:end], flags=re.M)
    write(path, original[:start] + "style=kvantum\n" + preferences + remaining[end:])


def tab_panel_svg(radius: int, border: str) -> str:
    # Kvantum stretches the straight pieces and leaves the four corners intact.
    name = "serpantinum-tabframe-normal"
    parts: list[str] = []
    for side, width, height, x, y in (
        ("top", 1, radius, 0, 0),
        ("right", radius, 1, radius - 1, 0),
        ("bottom", 1, radius, 0, radius - 1),
        ("left", radius, 1, 0, 0),
    ):
        parts.extend((
            f'<g id="{name}-{side}">',
            # Preserve the frame dimensions when Kvantum scales the SVG element.
            f'<rect width="{width}" height="{height}" fill-opacity="0"/>',
            f'<rect x="{x}" y="{y}" width="1" height="1" fill="{border}"/>',
            "</g>",
        ))

    if radius == 1:
        path = "M 0 0 H 1 V 1 H 0 Z"
    else:
        inner = radius - 1
        outer_path = f"M {radius} 0 A {radius} {radius} 0 0 0 0 {radius} H {radius} Z"
        inner_path = f"M {radius} 1 A {inner} {inner} 0 0 0 1 {radius} H {radius} Z"
        path = f"{outer_path} {inner_path}"
    for corner, transform in (
        ("topleft", "translate(0 0)"),
        ("topright", f"translate({radius} 0) scale(-1 1)"),
        ("bottomright", f"translate({radius} {radius}) scale(-1 -1)"),
        ("bottomleft", f"translate(0 {radius}) scale(1 -1)"),
    ):
        parts.extend((
            f'<g id="{name}-{corner}" transform="{transform}">',
            f'<path fill="{border}" fill-rule="evenodd" d="{path}"/>',
            "</g>",
        ))
    # Keep the stock connectors between the selected tab and the panel.
    for side in ("left", "right"):
        parts.append(f'<use id="{name}-top-{side}junct" xlink:href="#tabframe-normal-top-{side}junct"/>')
    return "\n".join(parts)


def render_theme(
    template: Path, colors: dict[str, str], light: bool, opacity: str, radius: int,
) -> tuple[str, str]:
    config = configparser.ConfigParser(interpolation=None)
    _ = config.read(template.with_suffix(".kvconfig"))
    general = config["%General"]
    general["comment"] = "KvArc controls with the Serpantinum palette"
    general["composite"] = "true"
    general["animate_states"] = "true"
    general["translucent_windows"] = "true"
    # Niri blurs behind the alpha channel, and the controls retain their own opacity.
    general["blurring"] = "false"
    general["popup_blurring"] = "false"

    palette = config["GeneralColors"]
    for key, role in {
        "window": "surface_container", "base": "surface_container_low", "alt.base": "surface_container",
        "button": "surface_container_high", "light": "surface_container_highest",
        "mid.light": "surface_container_high", "dark": "outline_variant", "mid": "outline",
        "shadow": "shadow", "highlight": "primary_container", "inactive.highlight": "secondary_container",
        "tooltip.base": "inverse_surface", "text": "on_surface", "window.text": "on_surface",
        "button.text": "on_surface", "disabled.text": "outline", "tooltip.text": "inverse_on_surface",
        "highlight.text": "on_primary_container", "link": "primary", "link.visited": "tertiary",
        "progress.indicator.text": "on_primary",
    }.items():
        palette[key + ".color"] = colors[role]

    config["Window"] = {"interior": "true", "interior.element": "serpantinum-solid"}
    config["WindowTranslucent"] = {"interior": "true", "interior.element": "serpantinum-glass"}
    config["DialogTranslucent"] = {"inherits": "WindowTranslucent"}

    # KvArc already provides expanded shapes for these controls.
    for widget in ("PanelButtonCommand", "ComboBox", "LineEdit", "Progressbar", "ProgressbarContents"):
        config[widget]["frame.expansion"] = str(radius)

    # A tab panel shares the window's background and its existing alpha.
    frame = config["TabFrame"]
    frame["frame.element"] = "serpantinum-tabframe"
    frame["interior"] = "false"
    panel_radius = max(1, radius)
    for side in ("top", "right", "bottom", "left"):
        frame[f"frame.{side}"] = str(panel_radius)
    border = svg_color("d2d2d2" if light else "22252e", colors, light)
    panel = tab_panel_svg(panel_radius, border)

    output = io.StringIO()
    config.write(output, space_around_delimiters=False)

    svg = template.with_suffix(".svg").read_text()
    svg = PAINT.sub(lambda match: match[1] + svg_color(match[2], colors, light), svg)
    background = colors["surface_container"]
    windows = "".join(
        f'<rect id="serpantinum-{kind}-{state}" width="1" height="1" fill="{background}" fill-opacity="{alpha}"/>\n'
        for kind, alpha in (("solid", "1"), ("glass", opacity))
        for state in ("normal", "inactive")
    )
    return output.getvalue(), svg.replace("</svg>", windows + panel + "\n</svg>", 1)


def main() -> None:
    palette_path, config_path, opacity, radius, templates_path = sys.argv[1:]
    data = cast(dict[str, object], json.loads(Path(palette_path).read_text()))
    variants = cast(dict[str, dict[str, dict[str, str]]], data["colors"])
    colors = {
        role: value
        for role, variant in variants.items()
        if (value := variant.get("default", {}).get("color", "")) and re.fullmatch(r"#[\da-fA-F]{6}", value)
    }
    light = data.get("mode") == "light"
    name = "KvArc" if light else "KvArcDark"
    try:
        config, svg = render_theme(Path(templates_path) / name / name, colors, light, opacity, int(radius))
    except KeyError:
        # Keep the existing theme while Serpantinum regenerates its palette.
        return

    config_root = Path(config_path)
    theme = config_root / "Kvantum/Serpantinum"
    write(theme / "Serpantinum.svg", svg)
    write(theme / "Serpantinum.kvconfig", config)
    for qtct in ("qt5ct", "qt6ct"):
        select_style(config_root / qtct / f"{qtct}.conf")


if __name__ == "__main__":
    main()
