// TimeSaver's commands start with / in Claude and with $ in the ChatGPT app
// and Codex, where typing / no longer lists them (Events 4939501 and 4940225).
// Sentences are written, stored, compared and sent with /. Only a message
// on its way to the person's screen goes through shownCommands, which swaps
// the / at the start of one of TimeSaver's own command names for $ when the
// app showing it is the ChatGPT app or Codex. In Claude, or when the app is
// not known, the text comes back unchanged.
//
// This file is kept twice, byte for byte: mts-install/runtime/shown-commands.ts
// in the engine part of the release and mts-install/plugin/scripts/shown-commands.ts
// in the plugin part. The two parts can be on a computer in different versions,
// and setup runs the engine before the plugin is laid beside it, so each part
// imports only its own copy. Change both together.
//
// The same rules are kept in three more copies: the shown_words shell function
// in timesaver-setup.sh and in bun-runtime.sh, and Show-Commands in
// codex-windows.ps1, which has no sentence rule because no message it shows
// names Claude. Keep all five in step: shown-commands.test.ts checks that the
// two TypeScript copies are the same bytes and that the others agree with them.

export const APPS = ["Claude app", "Claude Code", "Codex", "ChatGPT app", "not known"] as const;
export type App = typeof APPS[number];

// The way TimeSaver already tells the apps apart (it was team-message.ts's own
// check): Claude's marks first, then any Codex mark.
export function showingApp(env: NodeJS.ProcessEnv = process.env): App {
	if (["desktop", "claude-desktop", "claude-app"].includes(env.CLAUDE_CODE_ENTRYPOINT ?? "")) return "Claude app";
	if (env.CLAUDECODE || env.CLAUDE_CODE_SESSION_ID) return "Claude Code";
	if ((env.CODEX_INTERNAL_ORIGINATOR_OVERRIDE ?? "").toLowerCase().includes("chatgpt")) return "ChatGPT app";
	if (["CODEX_THREAD_ID", "CODEX_SESSION_ID", "CODEX_INTERNAL_ORIGINATOR_OVERRIDE", "CODEX_CLI_PATH", "CODEX_SANDBOX"].some(name => env[name])) return "Codex";
	return "not known";
}

// True when the message will be read in the ChatGPT app or Codex. A Codex hook
// may carry none of the marks above, so a hook that has PLUGIN_ROOT and no
// CLAUDE_PROJECT_DIR counts as Codex, the check session-start.ts and
// bun-runtime.sh already make (Claude Code sets CLAUDE_PROJECT_DIR for its hooks).
// A caller told the app some other way (team-message.ts's --app) passes it.
export function showsDollarCommands(env: NodeJS.ProcessEnv = process.env, app: App = showingApp(env)): boolean {
	if (app === "Codex" || app === "ChatGPT app") return true;
	if (app !== "not known") return false;
	return Boolean(env.PLUGIN_ROOT) && !env.CLAUDE_PROJECT_DIR;
}

// TimeSaver's own commands, whole. Nothing else is swapped.
export const TIMESAVER_COMMANDS = ["install-mts", "mindyend", "mindyhelp", "mindyload", "mindysave", "mindysearch", "mindyteam", "timesaver-off", "timesaver-on", "timesaver-remove", "timesaver-reports-off", "timesaver-reports-on"] as const;

// A / right after a letter, digit, _, ., :, /, ~ or - belongs to a path or a
// web address (~/mindyend, https://x/mindyteam), so it is left alone. A name
// followed by a letter, digit, _, - or / is a longer name or a folder, also left.
const BEFORE = new Set("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.:/~-");
const AFTER = new Set("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-/");

function swapSentence(sentence: string): string {
	// A sentence that names Claude tells the person what to type in Claude
	// ("type /install-mts in Claude"), so it keeps / wherever it is shown.
	if (sentence.includes("Claude")) return sentence;
	let shown = "";
	for (let at = 0; at < sentence.length; at++) {
		const char = sentence[at]!;
		if (char === "/" && (at === 0 || !BEFORE.has(sentence[at - 1]!))) {
			const name = TIMESAVER_COMMANDS.find(name => sentence.startsWith(name, at + 1) && !AFTER.has(sentence[at + 1 + name.length] ?? ""));
			if (name) { shown += "$"; continue; }
		}
		shown += char;
	}
	return shown;
}

// One sentence ends at a full stop, ! or ? followed by spaces or tabs, or at the end of a line.
function sentences(line: string): string[] {
	const parts: string[] = [];
	let rest = line;
	for (let end = rest.search(/[.!?][ \t]+/); end !== -1; end = rest.search(/[.!?][ \t]+/)) {
		const after = end + 1 + /^[ \t]+/.exec(rest.slice(end + 1))![0].length;
		parts.push(rest.slice(0, after));
		rest = rest.slice(after);
	}
	parts.push(rest);
	return parts;
}

export function shownCommands(text: string, env: NodeJS.ProcessEnv = process.env, app: App = showingApp(env)): string {
	if (!showsDollarCommands(env, app)) return text;
	return text.split("\n").map(line => sentences(line).map(swapSentence).join("")).join("\n");
}
