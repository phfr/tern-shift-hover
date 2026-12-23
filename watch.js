// Prints "pause" when the mouse moves with Shift held while the app that
// started this script is in front, and "resume" once Shift is released.
// Reads the Shift state only, never which keys are typed, so macOS asks for no
// permission.
ObjC.import("AppKit");
ObjC.bindFunction("getppid", ["int", []]);
ObjC.bindFunction("usleep", ["int", ["unsigned int"]]);

const SHIFT = 0x20000;
const POLL_US = 25000;

function print(line) {
	$.NSFileHandle.fileHandleWithStandardOutput.writeData(
		$(line + "\n").dataUsingEncoding($.NSUTF8StringEncoding),
	);
}

// The owner of the frontmost normal window. NSWorkspace's answer would go
// stale here, as it only updates in a run loop.
function frontPid() {
	const onScreen = $.kCGWindowListOptionOnScreenOnly | $.kCGWindowListExcludeDesktopElements;
	const windows = ObjC.castRefToObject($.CGWindowListCopyWindowInfo(onScreen, 0));
	for (let i = 0; i < windows.count; i++) {
		const info = windows.objectAtIndex(i);
		if (info.objectForKey("kCGWindowLayer").intValue === 0) {
			return info.objectForKey("kCGWindowOwnerPID").intValue;
		}
	}
	return -1;
}

function run() {
	const parent = $.getppid();
	let start = null; // where the mouse was when Shift went down
	let decided = false; // the mouse has moved since
	let paused = false;
	for (let poll = 1; poll % 40 || $.getppid() === parent; poll++) {
		if (Number($.CGEventSourceFlagsState(0)) & SHIFT) {
			if (!decided) {
				const at = $.NSEvent.mouseLocation;
				start = start || { x: at.x, y: at.y };
				if (at.x !== start.x || at.y !== start.y) {
					decided = true;
					if (frontPid() === parent) {
						paused = true;
						print("pause");
					}
				}
			}
		} else if (start) {
			if (paused) print("resume");
			start = null;
			decided = paused = false;
		}
		$.usleep(POLL_US);
	}
}
