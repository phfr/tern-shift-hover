// Runs watch.js with the macOS calls it makes replaced by a script of polls.
const source = require("fs").readFileSync(`${__dirname}/../watch.js`, "utf8");

const TERN = 7;
let failed = false;

// polls: [shift, mouse x, front pid] per poll; the last one repeats until the
// parent is gone.
function check(name, polls, want) {
	let poll = 0;
	const out = [];
	const now = () => polls[Math.min(poll, polls.length - 1)];
	const $ = (text) => ({ dataUsingEncoding: () => text });
	Object.assign($, {
		getppid: () => (poll < 30 ? TERN : 1),
		usleep: () => poll++,
		CGEventSourceFlagsState: () => (now()[0] ? 0x20000 : 0),
		CGWindowListCopyWindowInfo: () => ({
			count: 2,
			objectAtIndex: (i) => ({
				objectForKey: (key) => ({
					intValue: key === "kCGWindowLayer" ? (i ? 0 : 25) : i ? now()[2] : 99,
				}),
			}),
		}),
		NSEvent: { get mouseLocation() { return { x: now()[1], y: 0 }; } },
		NSFileHandle: { fileHandleWithStandardOutput: { writeData: (t) => out.push(t.trim()) } },
	});
	const ObjC = { import() {}, bindFunction() {}, castRefToObject: (ref) => ref };
	new Function("$", "ObjC", `${source}\nrun();`)($, ObjC);
	const ok = out.join() === want.join();
	failed ||= !ok;
	console.log(ok ? `ok   ${name}` : `FAIL ${name}: got [${out}], expected [${want}]`);
}

check("Shift with a moving mouse pauses until release",
	[[0, 1, TERN], [1, 1, TERN], [1, 5, TERN], [1, 9, TERN], [0, 9, TERN]], ["pause", "resume"]);
check("typing capitals with a still mouse does nothing",
	[[1, 1, TERN], [1, 1, TERN], [0, 1, TERN], [1, 1, TERN], [0, 1, TERN]], []);
check("moving without Shift does nothing", [[0, 1, TERN], [0, 5, TERN]], []);
check("another app in front does nothing", [[1, 1, 8], [1, 5, 8], [0, 5, 8]], []);
check("each press pauses again",
	[[1, 1, TERN], [1, 2, TERN], [0, 2, TERN], [1, 2, TERN], [1, 3, TERN], [0, 3, TERN]],
	["pause", "resume", "pause", "resume"]);
process.exit(failed ? 1 : 0);
