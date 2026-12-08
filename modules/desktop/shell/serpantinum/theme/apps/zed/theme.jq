def color($role):
  .colors[$role].default.color as $color
  | if ($color | type) == "string" and ($color | test("^#[0-9a-fA-F]{6}$"))
    then $color else error("Invalid palette color: " + $role) end;

(.mode | select(. == "light" or . == "dark") // error("Invalid palette mode")) as $mode
| color($background_role) as $background
# Zed draws its title and status bars outside the workspace background.
| ($background + $alpha) as $window_background
| color("surface_container_high") as $raised
| color("surface_container_highest") as $hover
| color("on_surface") as $text
| color("on_surface_variant") as $muted
| color("primary") as $accent
| color("primary_container") as $selection
| color("secondary") as $secondary
| color("tertiary") as $tertiary
| color("outline_variant") as $border
| color("on_primary_container") as $on_primary
| color("on_secondary_container") as $on_secondary
| color("on_tertiary_container") as $on_tertiary
| color("error") as $warm
| color("secondary_container") as $row_hover
| {
    "$schema": "https://zed.dev/schema/themes/v0.2.0.json",
    name: "Serpantinum",
    author: "Local configuration",
    themes: [{
      name: "Serpantinum",
      appearance: $mode,
      style: {
        "accents": [$accent, $secondary, $tertiary],
        "background.appearance": "transparent",
        "background": $window_background,
        "border": ($border + "66"),
        "border.focused": ($accent + "66"),
        "border.selected": ($accent + "66"),
        "border.variant": ($border + "66"),
        "conflict": color("on_error_container"),
        "created": $accent,
        "deleted": $warm,
        "drop_target.background": ($selection + "d9"),
        "editor.active_line.background": ($raised + $line_alpha),
        "editor.active_line_number": $accent,
        "editor.background": "#00000000",
        "editor.foreground": $text,
        "editor.gutter.background": "#00000000",
        "editor.indent_guide": $border,
        "editor.indent_guide_active": $muted,
        "editor.line_number": $muted,
        "element.background": $raised,
        "element.hover": ($row_hover + "b8"),
        "element.selected": (color("tertiary_container") + "e0"),
        "elevated_surface.background": $raised,
        "ghost_element.hover": $hover,
        "ghost_element.selected": $selection,
        "icon.muted": $secondary,
        "ignored": color("outline"),
        "modified": $tertiary,
        "panel.background": "#00000000",
        "panel.focused_border": ($accent + "aa"),
        "panel.overlay_background": $background,
        "panel.overlay_hover": $row_hover,
        "renamed": $on_tertiary,
        "search.match_background": $selection,
        "status_bar.background": $window_background,
        "surface.background": "#00000000",
        "tab.active_background": "#00000000",
        "tab.inactive_background": "#00000000",
        "tab_bar.background": "#00000000",
        "terminal.background": "#00000000",
        "terminal.foreground": $text,
        "text": $text,
        "text.accent": $accent,
        "text.muted": $muted,
        "title_bar.background": $window_background,
        "title_bar.inactive_background": $window_background,
        "toolbar.background": "#00000000",
        "players": [{background: $accent, cursor: $accent, selection: $selection}],
        "syntax": {
          "attribute": {color: $on_tertiary},
          "boolean": {color: $on_primary},
          "comment": {color: $muted, font_style: "italic"},
          "comment.doc": {color: $secondary, font_style: "italic"},
          "constant": {color: $on_primary},
          "constructor": {color: $on_tertiary},
          "enum": {color: $on_tertiary},
          "function": {color: $accent},
          "keyword": {color: $tertiary},
          "label": {color: $on_secondary},
          "namespace": {color: $on_tertiary},
          "number": {color: $warm},
          "operator": {color: $on_secondary},
          "preproc": {color: $tertiary},
          "property": {color: $on_secondary},
          "punctuation": {color: $muted},
          "punctuation.special": {color: $on_primary},
          "selector": {color: $accent},
          "selector.pseudo": {color: $tertiary},
          "string": {color: $secondary},
          "string.escape": {color: $on_primary},
          "string.regex": {color: $on_primary},
          "string.special": {color: $on_secondary},
          "tag": {color: $accent},
          "type": {color: $on_tertiary},
          "variable": {color: $text},
          "variable.parameter": {color: $on_secondary},
          "variable.special": {color: $on_primary},
          "variant": {color: $on_tertiary}
        }
      }
    }]
  }
