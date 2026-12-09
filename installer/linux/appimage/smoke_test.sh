#!/usr/bin/env bash
# Smoke test the AppImage on a minimal distribution without FUSE.
#
# Installs only an X server, Mesa and fontconfig, starts the AppImage as a
# regular user and checks that the main window opens. Everything else that Qt
# needs must come from the AppImage itself.
#
# Usage (as root inside the target container): smoke_test.sh <AppImage>
set -euo pipefail

APPIMAGE="$(readlink -f "$1")"

if command -v apt-get >/dev/null; then
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -qq
    apt-get install -y -qq --no-install-recommends xvfb x11-utils libgl1 libegl1 libfontconfig1 libdbus-1-3 >/dev/null
elif command -v dnf >/dev/null; then
    dnf install -y -q epel-release >/dev/null 2>&1 || true
    # xwininfo is in xorg-x11-utils on EL8/EL9 and in its own package on recent Fedora.
    xwininfo_pkg=xorg-x11-utils
    if dnf list -q xwininfo >/dev/null 2>&1; then
        xwininfo_pkg=xwininfo
    fi
    dnf install -y -q xorg-x11-server-Xvfb "${xwininfo_pkg}" mesa-libGL mesa-libEGL fontconfig dbus-libs util-linux >/dev/null
fi

useradd -m tester
install -m 755 -o tester "${APPIMAGE}" /home/tester/app.AppImage

runuser -l tester -c '
set -u
Xvfb :99 -screen 0 1280x1024x24 >/dev/null 2>&1 &
export DISPLAY=:99
sleep 2
./app.AppImage >app.log 2>&1 &
app_pid=$!
for _ in $(seq 1 60); do
    sleep 2
    if ! kill -0 "${app_pid}" 2>/dev/null; then
        break
    fi
    if xwininfo -root -tree 2>/dev/null | grep -q "Antenna Wizard"; then
        echo "Main window opened."
        exit 0
    fi
done
cat app.log
echo "The main window did not open." >&2
exit 1
'
