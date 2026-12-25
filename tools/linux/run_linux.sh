#!/bin/bash
# Compiles the demo for Linux on the Windows PC (no Linux GameMaker needed) and runs its autotest in the Ubuntu machine's
# desktop with its `lxrun` helper. GMGestures is all GML: nothing to build for Linux first.
#     bash tools/linux/run_linux.sh [output folder]
cd "$(dirname "$0")/../.." || exit 1
OUT="${1:-_work/linux}"; rm -rf "$OUT"; mkdir -p "$OUT"; W='C:\gmx\gmgestures\lin'
ssh windowspc "(if exist $W rmdir /s /q $W) & mkdir $W\\src $W\\tools" >/dev/null 2>&1
tar cf - -C source --exclude=out --exclude=third_party --exclude=src --exclude=code_gen --exclude='*.zip' --exclude='*.dll' --exclude='*.dylib' GMGestures_gml \
  | ssh windowspc "cd /d $W\\src && tar xmf -" 2>/dev/null
# the runtime's Linux runner, from this machine's runtime when the PC's has no Linux module
LR=$(ls /c/ProgramData/GameMakerStudio2/Cache/runtimes/runtime-2024.14.4.268/linux/runner.zip 2>/dev/null)
[ -n "$LR" ] && scp -q "$LR" "windowspc:C:/gmx/gmgestures/linux_runner.zip" 2>/dev/null
scp -q tools/linux/compile_on_pc.sh "windowspc:C:/gmx/gmgestures/lin/tools/" 2>/dev/null
ssh windowspc '"C:\Program Files\Git\bin\bash.exe" /c/gmx/gmgestures/lin/tools/compile_on_pc.sh' 2>/dev/null
ssh windowspc "type $W\\lx.tar" 2>/dev/null | ssh ubuntuvm 'rm -rf ~/run/gmgestures; mkdir -p ~/run/gmgestures && tar xf - -C ~/run/gmgestures && chmod +x ~/run/gmgestures/GMGestures && echo GMGestures > ~/run/gmgestures/.program' 2>/dev/null
ssh ubuntuvm 'LXRUN_TIMEOUT=600 lxrun gmgestures GMGESTURES_AUTOTEST=1 </dev/null' > "$OUT/linux.txt" 2>/dev/null
# the test writes its lines to the runner's output too: lxrun keeps that in ~/run/<name>.runner.log
ssh ubuntuvm 'cat ~/run/gmgestures.runner.log' > "$OUT/runner.log" 2>/dev/null
grep -h "SUM\|HASH\|SPEED\|FAIL\|RESULT" "$OUT/runner.log" | sed 's/^\[gmgestures\] //'
ssh ubuntuvm 'rm -rf ~/run/gmgestures ~/run/gmgestures.runner.log ~/.config/GMGestures' 2>/dev/null; ssh windowspc "rmdir /s /q $W" >/dev/null 2>&1
