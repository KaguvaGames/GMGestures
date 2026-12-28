#!/bin/bash
# Renders the film of the duel on the Mac, after run_mac.sh has built the demo: pictures in the runner's save folder, show/0000.png...
D="${1:-/tmp/gmgestures}/bin/game.ios"; RT=$(ls -d /Users/Shared/GameMakerStudio2/Cache/runtimes/runtime-* | sort -V | tail -1)
S="$HOME/Library/Application Support/com.yoyogames.macyoyorunner/show"; rm -rf "$S"; L=/tmp/gmgestures_show.log; rm -f $L
open -n -a "$RT/mac/YoYo Runner.app" --env GMGESTURES_SHOW=1 --stdout $L --stderr $L --args -game "$D"
sleep 5; for i in $(seq 1500); do pgrep -f "game $D" >/dev/null || break; sleep 1; done
pkill -f "game $D"; grep "ERROR\|RESULT" $L; ls "$S" | wc -l; echo "film done"
