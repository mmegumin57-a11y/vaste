#!/bin/bash
# Refabrique les imposteurs d'arbres (vues lointaines)
D="$(cd "$(dirname "$0")/.." && pwd)"; . "$D/tools/godot.sh"
timeout 200 "$G" --headless --path "$(cygpath -w "$D/game")" --import > /tmp/import.log 2>&1; grep -E "SCRIPT ERROR|SHADER ERROR|Parse Error|^ERROR" /tmp/import.log | head
timeout 90 "$G" --path "$(cygpath -w "$D/game")" --audio-driver Dummy --position -4000,100 --disable-vsync --quit-after 3000 res://scenes/bake.tscn 2>&1 | grep -E "ERROR|OK" | cut -c1-120
