set -euo pipefail

stamp="$STATE_DIRECTORY/last-success"
now=$(date +%s)

if [[ -e "$stamp" ]]; then
  last_run=$(stat --format=%Y -- "$stamp")
  # Compare UTC dates so timer jitter does not delay cleanup by a day.
  if (( now / 86400 - last_run / 86400 < 21 )); then
    exit 0
  fi
fi

nix-collect-garbage
nix store optimise
touch --date="@$now" -- "$stamp"
