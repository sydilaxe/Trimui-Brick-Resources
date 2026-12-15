#!/bin/sh
# Tools/tg5040/<Name>.pak/launch.sh: NextUI runs this as root, with its menu closed and the governor
# already at performance. IS_NEXT=yes, PLATFORM=tg5040, DEVICE=brick|brickpro|smartpro are set.
# The MustardOS template's launch.sh works here too (it needs nothing from MustardOS); this one is the
# minimum. See docs/nextui.md.
cd "$(dirname "$0")" || exit 1

# the stock firmware's libraries (its SDL2), as NextUI's own tools have them
export LD_LIBRARY_PATH="/usr/trimui/lib:/usr/lib:$LD_LIBRARY_PATH"
export HOME="$(pwd)"

[ -f log.txt ] && mv -f log.txt log.1.txt
# exit status 75: the app has just updated itself, so start the new version
while :; do
    ./myapp >> log.txt 2>&1
    st=$?
    echo "== myapp exited with status $st at $(date)" >> log.txt
    [ $st -eq 75 ] || break
done
sync
