{ lib }:
{ opacity, launcher ? false }:
''
  window-rule {
      match app-id="^kitty$"
      match app-id="^ski-file-manager$"
      match app-id="(?i)^(vlc|org[.]videolan[.]VLC)$"
      opacity ${opacity}
      background-effect {
          blur true
      }
  }
'' + lib.optionalString launcher ''

  layer-rule {
      match namespace="^launcher$"
      opacity ${opacity}
      background-effect {
          blur true
      }
  }
''
