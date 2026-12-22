#!/bin/sh
# The shell, lock screen, greeter and every tool of apps/, each loaded headless
# by `evaa check`.
#
# EVAA is the binary (default: evaa on PATH).
set -eu
cd "$(dirname "$0")/.."
evaa=${EVAA:-evaa}
# No pattern of the machine's: patty's folder is one that is not there.
EVA_PATTY_DIR=/nonexistent/patty
export EVA_PATTY_DIR
for role in shell lock greet; do
  set -- "$role/init.lua" --no-dbus --isolate --after 0
  [ "$role" = lock ] && set -- "$@" -- window preview
  EVA_DRY_RUN=1 "$evaa" check "$@"
done
for app in apps/*/app.lua apps/common/job/app.lua; do
  EVA_DRY_RUN=1 "$evaa" check "$app" --no-dbus --isolate --after 0
done
# Every tool's page, in the Tools window or Settings, opened in turn.
set -- shell/init.lua --no-dbus --isolate --after 3000
for tool in $(grep -o 'page = "apps\.[a-z]*\.page"' shell/tools_registry.lua | sed 's/.*apps\.\([a-z]*\)\.page.*/\1/'); do
  set -- "$@" --ipc "tools $tool"
done
EVA_DRY_RUN=1 "$evaa" check "$@" --ipc "settings input/shortcuts" --ipc "settings breaks"
# The capture tool past its first order: the panel up, then the selection, and
# at rest on standby.
EVA_DRY_RUN=1 "$evaa" check apps/screenshot/app.lua --no-dbus --isolate --after 800 -- capture open
EVA_DRY_RUN=1 "$evaa" check apps/screenshot/app.lua --no-dbus --isolate --after 800 -- screenshot screen
EVA_DRY_RUN=1 "$evaa" check apps/screenshot/app.lua --no-dbus --isolate --after 800 -- standby
