#!/usr/bin/env bash
# Sends a Matrix notification when the Troodon 3D printer needs attention.
# The printer calls this script from the M600 macro. Klipper runs it through
# the gcode_shell_command extra (RUN_SHELL_COMMAND). All arguments form the
# message body.
#
# Deploy target: troodon host, ~/scripts/troodon-notify-matrix.sh.
# Copy the file to the host after each change. GitOps does not deploy host
# scripts.
# The token is not in this file. The script reads
# ~/.config/troodon-notify/config on the host.
set -u

CFG="$HOME/.config/troodon-notify/config"
if [ -r "$CFG" ]; then . "$CFG"; else echo "missing config: $CFG" >&2; exit 1; fi

if [ $# -gt 0 ]; then MSG="$*"; else MSG="Troodon needs attention."; fi
# Quotes would break the JSON body below.
MSG=$(printf '%s' "$MSG" | tr -d '"\\')

# Attach the current print, if any. Moonraker listens on localhost only.
FILE=$(curl -s --max-time 3 -X POST localhost:7125/printer/objects/query \
  -H 'Content-Type: application/json' \
  -d '{"objects":{"print_stats":["filename"]}}' \
  | sed -n 's/.*"filename":"\([^"]*\)".*/\1/p')
[ -n "$FILE" ] && MSG="$MSG Print: $FILE"

TXN="troodon$(date +%s)$$"
RESP=$(curl -s --max-time 8 -X PUT \
  "$MATRIX_HOMESERVER/_matrix/client/v3/rooms/$MATRIX_ROOM/send/m.room.message/$TXN" \
  -H "Authorization: Bearer $MATRIX_TOKEN" \
  -H 'Content-Type: application/json' \
  -d "{\"msgtype\":\"m.text\",\"body\":\"$MSG\"}")

# Use m.text. Element does not notify for m.notice messages.
if printf '%s' "$RESP" | grep -q '"event_id"'; then
  echo "sent: $MSG"
else
  echo "send failed: $RESP" >&2
  exit 1
fi
