BEGIN {
  preference = key "=" value
}

/^[[:space:]]*\[/ {
  in_settings = ($0 ~ /^[[:space:]]*\[Settings\][[:space:]]*$/)
  print
  if (in_settings && !written) {
    print preference
    written = 1
  }
  next
}
in_settings && $0 ~ ("^[[:space:]]*" key "[[:space:]]*=") { next }
in_settings && key == "gtk-interface-color-scheme" &&
  /^[[:space:]]*gtk-application-prefer-dark-theme[[:space:]]*=/ { next }
{ print }

END {
  if (!written) {
    print "[Settings]"
    print preference
  }
}
