import { accessSync, appendFileSync, closeSync, constants, lstatSync, mkdirSync, openSync, readFileSync, readdirSync, realpathSync, renameSync, rmSync, statSync, writeFileSync } from "node:fs";
import { join, resolve, win32 } from "node:path";
import { randomUUID } from "node:crypto";
import { homedir } from "node:os";
import { dirname } from "node:path";
import { shownCommands } from "../scripts/shown-commands";

const HOME_MISSING = "Sorry, MINDy TimeSaver couldn’t find your home folder, so it stopped before it could run. Please start a new session and try again. If you see this message again, go to https://install.mindy.build/help and follow the instructions there.";
const SETUP_MISSING = "Sorry, MINDy TimeSaver isn’t fully set up on this computer. Please type /install-mts to finish setup, then try again.";
const UPDATE_NEEDED = "Sorry, MINDy TimeSaver couldn’t do that because it needs an update. Please type /install-mts to update TimeSaver, then try again.";
const REMOVAL_PREFLIGHT = "Sorry, MINDy TimeSaver couldn’t check the files it needs for removal. It stopped before removing anything, and your saves are still where they were. Please type /mindyteam for help.";
const REMOVAL_NOT_CONFIRMED = "Sorry, TimeSaver couldn’t confirm that removal finished. Team MINDy can help you check what remains. Please leave the remaining files where they are. Go to https://install.mindy.build/help and follow the instructions there. Sorry this has left you with more to do.";
const ALREADY_REMOVED = "MINDy TimeSaver was already removed from this computer.";

// Also used by the installed mtsFolderPlace on Windows. The public hook can use it
// even when the installed saves folder is unavailable.
export function mtsFolderPlace(contentRoot: string, home: string): string {
 const name = win32.basename(contentRoot), parent = win32.dirname(contentRoot);
 const pathFromHome = win32.relative(home, parent);
 if (!pathFromHome) return `in a folder called ${name} in your home folder`;
 if (pathFromHome.toLowerCase() === "desktop") return `on your Desktop, in a folder called ${name}`;
 if (pathFromHome.toLowerCase() === "documents") return `in your Documents, in a folder called ${name}`;
 const parts = pathFromHome.split(win32.sep);
 if (!win32.isAbsolute(pathFromHome) && parts[0] !== "..") {
  return `in your home folder, inside ${parts.join(", then ")}, in a folder called ${name}`;
 }
 return `in a folder called ${name}, inside ${win32.basename(parent) || parent}`;
}

const PRIVACY = "timesaver-install/runtime/privacy.ts";
const TRANSCRIPT = "MY-MIND/MY-SYSTEM/utilities/transcript.ts";
const READER = "timesaver-install/runtime/read-memory.ts";
const EVENTS = "timesaver-install/runtime/read-events.ts";
const MEMORY = "timesaver-install/runtime/memory.ts";
const WRITER = "timesaver-install/runtime/timesaver-write.ts";
const FAILURE = "bin/save-failure.ts";
const HOOKS_CHECK = "timesaver-install/runtime/codex-hooks-check.ts";
const TEAM = "timesaver-install/runtime/team-message.ts";
const MOVE = "timesaver-install/runtime/move.ts";
const REMOVE = "timesaver-install/runtime/remove.ts";
const CAPTURE_WORKER = "timesaver-install/runtime/timesaver-capture-worker.ts";
const CHAT_MARKER = /^[0-9a-f-]{8}-[0-9a-f-]{4}-[0-9a-f-]{4}-[0-9a-f-]{4}-[0-9a-f-]{12}$/;
const DAY = 86_400_000;

function contentFromRecord(state: string, home: string): string | undefined {
	try {
		const record = JSON.parse(readFileSync(join(state, "install-state.json"), "utf8"));
		return typeof record.contentRoot === "string" ? record.contentRoot : join(home, "timesaver");
	} catch { return undefined; }
}

function canonicalContentRoot(configured: string): string {
	if (!statSync(configured).isDirectory()) throw new Error();
	return realpathSync(configured);
}

function refuseUnreachable(configured: string, home: string): number {
	process.stderr.write(`MTS_SAVE_REFUSED\nMINDy TimeSaver cannot reach your saves folder ${mtsFolderPlace(configured, home)}. Reconnect its disk or cloud folder, then try again. Your existing saves have not been changed.\n`);
	return 1;
}

type Argument = string | RegExp;
type InputKind = "text" | "entries";
type CommandRule = { args: Argument[]; stdin?: InputKind; gate?: "early" | "check" | "wrap" };
// The installed CLIs also look for flags anywhere in argv.
const value = /^(?!--)[\s\S]+$/;
const commandRules: CommandRule[] = [
	{ args: [READER, "--sessions"] },
	{ args: [READER, "--search", "-"], stdin: "text" },
	{ args: [READER, "--path", value] },
	{ args: [READER, "latest"] },
	{ args: [READER, "--browse"] },
	{ args: [EVENTS, "--kind", /^(?:decision|commitment|both)$/, "--saved-from", /^(?:\d{4}-\d{2}-\d{2}|any)$/, "--saved-to", /^(?:\d{4}-\d{2}-\d{2}|any)$/, "--about", "-"], stdin: "text" },
	{ args: [EVENTS, "--due", "today"] },
	{ args: [EVENTS, "--due", "today", "--kind", /^(?:decision|commitment|both)$/, "--saved-from", /^(?:\d{4}-\d{2}-\d{2}|any)$/, "--saved-to", /^(?:\d{4}-\d{2}-\d{2}|any)$/, "--about", "-"], stdin: "text" },
	{ args: [MEMORY, "folders"] },
	// The memory checks the saving setting itself, and writes nothing while saving is off.
	{ args: [MEMORY, "clear-due-date", "--entry", value] },
	{ args: [PRIVACY, "save-check", MEMORY, "save-chat"], gate: "early" },
	{ args: [PRIVACY, "save-check"], gate: "early" },
	{ args: [MEMORY, "save-chat", "--slug", value, "--mode", "both"], gate: "wrap" },
	{ args: [MEMORY, "save-chat", "--slug", value, "--transcript", value, "--mode", "both"], gate: "wrap" },
	{ args: [WRITER, "-", "--slug", value], stdin: "entries", gate: "check" },
	{ args: [WRITER, "-", "--slug", value, "--entry-marker", /^[A-Z][A-Z0-9_]*$/], stdin: "entries", gate: "check" },
	{ args: [TRANSCRIPT, "codex-current-save", "--slug", value], gate: "wrap" },
	{ args: [FAILURE, "--note", "--harness", "codex", "--reason", "chat copy not confirmed"] },
	{ args: [FAILURE, "--harness", "codex", "--reason", /^(?:write not confirmed|writer exit [0-9]{1,3})$/] },
	{ args: [HOOKS_CHECK] },
	{ args: [FAILURE, "--tell"] },
	{ args: [TEAM], stdin: "text" },
	{ args: [TEAM, "--app", /^(?:Codex|ChatGPT app)$/], stdin: "text" },
	{ args: [PRIVACY, /^(?:off|on|reports-off|reports-on)$/] },
	{ args: [MOVE, /^(?:[a-z]:[\\/]|[\\/]{2}[^\\/]+[\\/][^\\/]+)[\s\S]*$/i] },
	{ args: [REMOVE, "choice"] },
];

export { HOME_MISSING, SETUP_MISSING };

export function resolveWindowsHome(): string | undefined {
	try {
		const home = process.env.HOME || process.env.USERPROFILE || homedir();
		return home && statSync(home).isDirectory() ? home : undefined;
	} catch { return undefined; }
}

// A message this launcher shows goes through shown, which gives TimeSaver's commands in the app's own form.
export function prepareCommandEnvironment(shown: (text: string) => string = text => shownCommands(text)): string | undefined {
	const home = process.env.HOME;
	if (!home) {
		process.stderr.write(HOME_MISSING + "\n");
		return;
	}
	const state = process.env.MTS_STATE_ROOT;
	const configured = process.env.MTS_CONTENT_ROOT || (state && contentFromRecord(state, home));
	if (!state || !configured) {
		process.stderr.write(shown(SETUP_MISSING) + "\n");
		return;
	}
	let root: string;
	try { root = canonicalContentRoot(configured); }
	catch { refuseUnreachable(configured, home); return; }
	try {
		const marker = join(root, "timesaver.json");
		if (!statSync(marker).isFile()) throw new Error();
		accessSync(marker, constants.R_OK);
	} catch {
		process.stderr.write(`MTS_SAVE_REFUSED\n${shown(UPDATE_NEEDED)}\n`);
		return;
	}

	process.env.MTS_PRODUCT = "mts";
	process.env.MTS_CONTENT_ROOT = root;
	process.env.MTS_RUNTIME_SCRATCH_DIR ||= join(state, "runtime-scratch");
	return root;
}

export function runInstalledCommand<T extends "pipe" | "inherit">(args: string[], cwd: string, output: T, stdin: Buffer | "ignore" | "inherit" = "ignore") {
	return Bun.spawnSync([process.execPath, ...args], {
		cwd, env: process.env, stdin, stdout: output, stderr: output,
	});
}

function saveCheck(root: string, args: string[]): number {
	return runInstalledCommand([join(root, PRIVACY), "save-check", ...args], root, "inherit").exitCode ?? 1;
}

// The registered launcher accepts the memory interface's argv and stdin. The
// public PowerShell Command entry still accepts only its own request rules.
function runMemory(args: string[]): number {
	process.env.HOME = resolveWindowsHome() ?? "";
	process.env.MTS_STATE_ROOT = dirname(dirname(process.execPath));
	// What import-old-memory prints is kept by the program that asked for it and shown again later,
	// perhaps in another app, so this launcher's own messages for it keep / and that program swaps them there.
	const root = prepareCommandEnvironment(args[0] === "import-old-memory" ? text => text : undefined);
	if (!root) return 1;

	const [operation, flag] = args;
	const wrap = operation === "save-chat" || operation === "landmark";
	const write = operation === "write-memory" && !(args.length === 2 && flag === "--quote-labels");
	if (wrap || write) {
		const status = saveCheck(root, [MEMORY, ...args]);
		if (status !== 0) return status === 2 ? 0 : 1;
	}
	const command = wrap ? [PRIVACY, "save-run", MEMORY, ...args] : [MEMORY, ...args];
	return runInstalledCommand(command, root, "inherit", "inherit").exitCode ?? 1;
}

async function runCapture(jobId: string | undefined): Promise<number> {
	if (!jobId) return 1;
	process.env.HOME = resolveWindowsHome() ?? "";
	if (process.env.HOME) process.env.MTS_STATE_ROOT ||= join(process.env.HOME, ".timesaver");
	const root = prepareCommandEnvironment();
	if (!root) return 1;
	const gate = runInstalledCommand([join(root, PRIVACY), "check", ""], root, "inherit").exitCode;
	if (gate !== 0) return gate === 2 ? 0 : 1;

	const worker = join(root, CAPTURE_WORKER);
	const { start, buildMtsWorkerEnvironment } = await import(join(root, "timesaver-install/plugin/scripts/session-start.ts"));
	const logs = join(process.env.MTS_STATE_ROOT!, "logs");
	mkdirSync(logs, { recursive: true, mode: 0o700 });
	process.chdir(root);
	start("capture", worker, logs, buildMtsWorkerEnvironment(), ["--job-id", jobId], true);
	return 0;
}

async function readRequest() {
	// The first line is the request. For the writer, all bytes after that line are its stdin.
	const bytes = Buffer.from(await Bun.stdin.arrayBuffer());
	const separator = bytes.indexOf(0x0a);
	const requestLine = separator < 0 ? bytes : bytes.subarray(0, separator);
	// Windows PowerShell 5.1 can prepend a UTF-8 BOM to the redirected request.
	const request: unknown = JSON.parse(requestLine.toString("utf8").replace(/^\uFEFF/, ""));
	if (!request || typeof request !== "object" || !("args" in request) || "stdinJson" in request) return;
	const { args } = request;
	if (!Array.isArray(args) || !args.every(arg => typeof arg === "string" && !arg.includes("\0"))) return;
	const entries = separator < 0 ? undefined : bytes.subarray(separator + 1);
	let input: { kind: InputKind; bytes: Buffer } | undefined;
	if ("stdin" in request) {
		if (entries?.length || typeof request.stdin !== "string") return;
		input = { kind: "text", bytes: Buffer.from(request.stdin + "\n", "utf8") };
	} else if (entries?.length) {
		input = { kind: "entries", bytes: entries };
	}
	return { args: args as string[], input };
}

async function runCommand(): Promise<number> {
	const request = await readRequest();
	if (!request) return 1;
	const { args, input } = request;
	const rule = commandRules.find(rule => rule.args.length === args.length
		&& rule.args.every((part, i) => typeof part === "string" ? args[i] === part : part.test(args[i])));
	if (!rule || rule.stdin !== input?.kind) return 1;
	const root = prepareCommandEnvironment();
	if (!root) return 1;
	const run = (args: string[], stdin?: Buffer) => runInstalledCommand(args, root, "inherit", stdin).exitCode ?? 1;

	if (rule.gate === "early") {
		const status = run([join(root, PRIVACY), ...args.slice(1)]);
		return status === 0 || status === 2 ? 0 : 1;
	}
	if (rule.gate) {
		const status = saveCheck(root, args);
		if (status !== 0) return status === 2 ? 0 : 1;
		if (rule.gate === "wrap") return run([PRIVACY, "save-run", ...args]);
	}
	return run([join(root, args[0]), ...args.slice(1)], input?.bytes);
}

async function runRemove(): Promise<number> {
	const request = await readRequest();
	if (!request || request.input !== undefined || request.args.length !== 1) return 1;
	const [answer] = request.args;
	if (answer !== "keep" && answer !== "delete") return 1;
	const wrapper = resolve(import.meta.dir, "../scripts/timesaver-remove.ts");
	const args = [wrapper, answer, "--windows-codex"];
	if (process.env.MTS_CODEX_REMOVAL_CLEANUP_ONLY === "1") args.push("--cleanup-only");
	return runInstalledCommand(args, process.cwd(), "inherit").exitCode ?? 1;
}

function sessionId(payload: Buffer): string {
	const id: unknown = JSON.parse(payload.toString("utf8"))?.session_id;
	return typeof id === "string" ? id : "";
}

function info(path: string) {
	return lstatSync(path, { throwIfNoEntry: false });
}

function noteSessionStart(state: string, payload: Buffer): void {
	try {
		if (!info(state)?.isDirectory() || info(join(state, "removed.json")) || info(join(state, "remove-transaction.json"))) return;
		const folder = join(state, "codex-hooks-ran");
		mkdirSync(folder, { recursive: true, mode: 0o700 });
		if (!info(folder)?.isDirectory()) return;
		let id = "";
		try { id = sessionId(payload); } catch {}
		id = (id || process.env.CODEX_THREAD_ID || "").toLowerCase();
		const mark = join(folder, id);
		if (CHAT_MARKER.test(id)) {
			try {
				const existing = info(mark);
				if (!existing || existing.isFile()) {
					const flags = constants.O_CREAT | constants.O_WRONLY | constants.O_TRUNC | constants.O_NOFOLLOW;
					closeSync(openSync(mark, flags, 0o600));
				}
			} catch {}
		}
		const now = Date.now(), temporary = join(folder, `last-ran.${randomUUID()}`);
		try {
			writeFileSync(temporary, `${Math.floor(now / 1000)}\n`, { flag: "wx", mode: 0o600 });
			renameSync(temporary, join(folder, "last-ran"));
		} finally { if (info(temporary)) rmSync(temporary, { force: true }); }
		const pruned = join(folder, "pruned"), previous = info(pruned);
		if (previous && (!previous.isFile() || Math.floor((now - previous.mtimeMs) / DAY) <= 0)) return;
		writeFileSync(pruned, "", { mode: 0o600, flag: previous ? "w" : "wx" });
		for (const entry of readdirSync(folder, { withFileTypes: true })) {
			if (!entry.isFile() || !CHAT_MARKER.test(entry.name)) continue;
			try {
				const file = join(folder, entry.name), marker = info(file);
				if (marker?.isFile() && Math.floor((now - marker.mtimeMs) / DAY) > 90) rmSync(file);
			} catch {}
		}
	} catch { /* A missing marker never stops the hook. */ }
}

async function runHook(mode: "SessionStart" | "PreCompact"): Promise<number> {
	const starting = mode === "SessionStart";
	const home = process.env.HOME, state = process.env.MTS_STATE_ROOT;
	if (!home) {
		if (starting) process.stderr.write(HOME_MISSING + "\n");
		return starting ? 1 : 0;
	}
	if (!state) return 0;
	process.env.MTS_PRODUCT = "mts";
	process.env.MTS_RUNTIME_SCRATCH_DIR ||= join(state, "runtime-scratch");

	const configured = process.env.MTS_CONTENT_ROOT || contentFromRecord(state, home);
	if (!configured) return 0; // There is no installed privacy reader to authorize logging.
	let root: string;
	try { root = canonicalContentRoot(configured); }
	catch { return starting ? refuseUnreachable(configured, home) : 0; }
	process.env.MTS_CONTENT_ROOT = root;
	let privacy: typeof import("../../runtime/privacy");
	try { privacy = await import(join(root, PRIVACY)); } catch { return 0; }
	const savingStatus = () => privacy.timeSaverStatus(state, false);
	const saving = savingStatus();
	if (saving.status !== 0) {
		if (starting) {
			const message = saving.message?.replace(/^(?:Mindy|MINDY) TimeSaver\b/, "MINDy TimeSaver");
			process.stdout.write(shownCommands(`${message} Tell the person this in one line.\n`));
		}
		return 0;
	}

	const run = (args: string[], stdin?: Buffer) => Bun.spawnSync([process.execPath, ...args], {
		cwd: root, env: process.env, stdin: stdin ?? "ignore", stdout: "pipe", stderr: "pipe",
	});
	const launcherFailed = "[codex-compaction] installed capture launcher failed";
	const log = (output: string) => {
		if (savingStatus().status !== 0) return;
		try {
			const logs = join(state, "logs");
			mkdirSync(logs, { recursive: true, mode: 0o700 });
			appendFileSync(join(logs, "codex-precompact.log"), output, { mode: 0o600 });
		} catch {}
	};
	const logResult = (result: ReturnType<typeof run>) => log(result.stdout.toString() + result.stderr.toString());
	const fail = (message: string) => {
		log(message + "\n");
		if (savingStatus().status !== 0) return 0;
		try { logResult(run(["bin/save-failure.ts", "--keep", "--harness", "codex", "--reason", "automatic save not started"])); } catch {}
		return 0;
	};

	const inCodex = Boolean(process.env.PLUGIN_ROOT) && !process.env.CLAUDE_PROJECT_DIR;
	let payload: Buffer | undefined;
	if (starting && inCodex) {
		payload = process.stdin.isTTY ? Buffer.alloc(0) : Buffer.from(await Bun.stdin.arrayBuffer());
		noteSessionStart(state, payload);
	}
	try { accessSync(join(root, "timesaver.json"), constants.R_OK); }
	catch { return starting ? 0 : fail(`MTS_SAVE_REFUSED\n${UPDATE_NEEDED}\n${launcherFailed}`); }
	if (starting) {
		const entrypoint = resolve(import.meta.dir, "../scripts/session-start.ts");
		const result = Bun.spawnSync([process.execPath, entrypoint], {
			cwd: root, env: process.env, stdin: payload ?? "inherit", stdout: "inherit", stderr: "inherit",
		});
		return result.exitCode ?? 1;
	}

	if (!process.env.PLUGIN_ROOT) return fail(`${SETUP_MISSING}\n${launcherFailed}`);
	payload = Buffer.from(await Bun.stdin.arrayBuffer());
	let id = process.env.CODEX_THREAD_ID;
	if (!id) {
		try { id = sessionId(payload).trim(); }
		catch { return fail("[codex-compaction] PreCompact payload is not valid JSON"); }
	}
	if (!id || [...id].length > 1024) return fail("[codex-compaction] chat could not be identified");
	process.env.CODEX_THREAD_ID = id;
	process.env.MTS_WINDOWS_CODEX_CAPTURE = "1";

	try {
		const args = [TRANSCRIPT, "codex-compaction-hook"];
		const check = run([PRIVACY, "save-check", ...args]);
		if (check.exitCode === 2) return 0;
		if (check.stdout.length || check.stderr.length) logResult(check);
		if (check.exitCode !== 0) return fail(launcherFailed);
		const capture = run([PRIVACY, "save-run", ...args], payload);
		logResult(capture);
		return capture.exitCode === 0 ? 0 : fail(launcherFailed);
	} catch { return fail(launcherFailed); }
}

function logLauncherError(mode: string, error: unknown): void {
	try {
		const state = process.env.MTS_STATE_ROOT;
		if (!state) return;
		const logs = join(state, "logs");
		if (mode !== "Remove" && !info(logs)) mkdirSync(logs, { mode: 0o700 });
		const detail = error instanceof Error ? `${error.name}: ${error.message}` : String(error);
		const stack = error instanceof Error ? error.stack : undefined;
		appendFileSync(join(logs, "capture-error.log"),
			`${new Date().toISOString()} [codex-windows] ${mode}: ${detail}\n${stack ? stack + "\n" : ""}`,
			{ mode: 0o600 });
	} catch { /* Logging must never change the launcher result. */ }
}

if (import.meta.main) {
	const mode = process.argv[2];
	if (mode === "Command" || mode === "Remove" || mode === "Memory" || mode === "Capture") {
		try {
			switch (mode) {
				case "Command": process.exitCode = await runCommand(); break;
				case "Remove": process.exitCode = await runRemove(); break;
				case "Memory": process.exitCode = runMemory(process.argv.slice(3)); break;
				case "Capture": process.exitCode = await runCapture(process.argv[3]); break;
			}
		}
		catch (error) {
			const message = mode === "Remove"
				? REMOVAL_NOT_CONFIRMED
				: "Sorry, MINDy TimeSaver couldn't complete that command. Please try again. If it still doesn't work, open https://install.mindy.build/help and follow the instructions there.";
			process.stderr.write(message + "\n");
			process.exitCode = 1;
			logLauncherError(mode, error);
		}
	} else if (mode === "SessionStart" || mode === "PreCompact") {
		try { process.exitCode = await runHook(mode); }
		catch (error) {
			process.exitCode = mode === "PreCompact" ? 0 : 1;
			logLauncherError(mode, error);
		}
	}
}

