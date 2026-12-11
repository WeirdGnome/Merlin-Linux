#!/bin/sh
# Merlin Linux: zatrzymuje PipeWire przy wylogowaniu z TDE
U="$(id -u)"
pkill -u "$U" -x pipewire-pulse 2>/dev/null
pkill -u "$U" -x wireplumber 2>/dev/null
pkill -u "$U" -x pipewire 2>/dev/null
exit 0
