#!/bin/bash
# Moves the mouse between two panes of a simulated Tern window, with a stand-in
# for the Shift watcher, then runs watch.js on simulated Shift and mouse input
# (needs node or bun). Your running Tern and its settings are not touched.
set -u
cd "$(dirname "$0")/.." || exit 1
unset ${!TERN_@}
work=$(mktemp -d) || exit 1
export TERN_CONFIG_DIR=$work/config
fifo=$work/fifo
sock=$work/ctl.sock
ctl() { tern ctl --control "$sock" "$@"; }
trap 'exec 3>&-; ctl quit >/dev/null 2>&1; kill $(jobs -p) 2>/dev/null; rm -rf "$work"' EXIT
mkdir -p "$TERN_CONFIG_DIR" "$work/plugins/shift-hover" "$work/plugins/aa-enable"
mkfifo "$fifo"
failed=0

cp plugin.toml "$work/plugins/shift-hover/"
sed "s|{ \"/usr/bin/osascript\".*\"watch.js\" }|{ \"/bin/cat\", \"$fifo\" }|" window.luau >"$work/plugins/shift-hover/window.luau"
grep -q "$fifo" "$work/plugins/shift-hover/window.luau" || { echo "FAIL no watcher to replace"; exit 1; }
# Headless windows start with default settings, which leave hover focus off.
cat >"$work/plugins/aa-enable/plugin.toml" <<'T'
schema = 1
id = "aa-enable"
name = "Enable"
version = "0.0.1"
window = "window.luau"
T
cat >"$work/plugins/aa-enable/window.luau" <<'T'
local function set(on)
	return function(cx) cx.settings:set("focus_follows_mouse", on) end
end
tern.command({ id = "on", title = "Hover on", run = set(true) })
tern.command({ id = "off", title = "Hover off", run = set(false) })
T

tern serve --control "$sock" --out "$work" >"$work/serve.log" 2>&1 &
for _ in {1..100}; do [ -S "$sock" ] && break; sleep 0.1; done

focused() { ctl state | jq -r '.focused.id // .focused.pane // .focused'; }
# hover X WANT LABEL: moves there and compares the focused pane.
hover() {
	ctl move "$1" 400 >/dev/null
	ctl move "$(($1 + 3))" 400 >/dev/null
	local got
	got=$(focused)
	if [ "$got" = "$2" ]; then echo "ok   $3"; else echo "FAIL $3: focus $got, expected $2"; failed=1; fi
}
say_watch() { echo "$1" >&3; sleep 0.5; ctl wait 50 >/dev/null; }

ctl size 1280 800 >/dev/null
ctl ready >/dev/null
ctl plugins load "$work/plugins" || exit 1
exec 3>"$fifo"
left=$(focused)
ctl split right >/dev/null
ctl wait 1000 >/dev/null
right=$(focused)
[ "$left" != "$right" ] || { echo "FAIL split"; exit 1; }

ctl plugins run plugin.aa-enable.on >/dev/null
hover 300 "$left" "without Shift, hovering focuses"
say_watch pause
hover 1000 "$left" "with Shift, hovering does not focus"
say_watch resume
hover 1000 "$right" "after Shift, hovering focuses again"
ctl plugins run plugin.aa-enable.off >/dev/null
say_watch pause
say_watch resume
hover 300 "$right" "a setting that was off stays off"
ctl plugins run plugin.aa-enable.on >/dev/null
say_watch pause
exec 3>&-
sleep 0.5
ctl wait 50 >/dev/null
hover 300 "$left" "a watcher that dies while paused turns hovering back on"

"$(command -v node || command -v bun)" tests/watch.test.js || failed=1
exit "$failed"
