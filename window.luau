--!nonstrict
-- Holding Shift while the mouse moves pauses Focus follows mouse.
--
-- Plugins can't see modifier keys or pointer moves, so watch.js reports them.
-- Tern saves every settings change, so the pause is recorded in tern.kv: one
-- cut short by a crash is undone at the next start.

local SETTING = "focus_follows_mouse"
local paused = false

local function pause(cx: WindowCx)
	if paused or not cx.settings:get(SETTING) then
		return
	end
	paused = true
	tern.kv.set("paused", true)
	cx.settings:set(SETTING, false)
end

local function resume(cx: WindowCx)
	if not paused then
		return
	end
	paused = false
	cx.settings:set(SETTING, true)
	tern.kv.set("paused", nil)
end

if tern.runtime.os ~= "macos" then
	tern.log.warn("Shift Hover only works on macOS")
	return
end

tern.timer(0, function(cx)
	if not paused and tern.kv.get("paused") then
		cx.settings:set(SETTING, true)
		tern.kv.set("paused", nil)
	end
end)

local watcher = tern.process.spawn({ "/usr/bin/osascript", "-l", "JavaScript", "watch.js" }, {
	stdout = function(line, cx)
		if line == "pause" then
			pause(cx)
		elseif line == "resume" then
			resume(cx)
		end
	end,
	exit = function(result, cx)
		resume(cx)
		tern.log.warn("the Shift watcher stopped: " .. result.stderr)
	end,
})

tern.on("unload", function(cx)
	watcher:kill()
	resume(cx)
end)
