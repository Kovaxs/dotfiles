#!/bin/sh
label=$("$HOME/.local/bin/pomo") || exit $?
[ -n "$label" ] || exit 0

# Keep the countdown at MM:SS even below ten minutes.
case $label in
  [0-9]:[0-9][0-9]) label="0$label" ;;
  *' '[0-9]:[0-9][0-9]) label="${label% *} 0${label##* }" ;;
esac
printf '%s | font=Menlo\n' "$label"
