#!/usr/bin/env bun
import { appendFileSync, existsSync, openSync, mkdirSync } from "node:fs";
import { join } from "node:path";
import { spawn, spawnSync } from "node:child_process";
import { shownCommands } from "./shown-commands";
const CODEX_CAPTURE_STARTER = "$ProgressPreference = 'SilentlyContinue'; $ErrorActionPreference = 'Stop'; Start-Process -FilePath 'powershell.exe' -ArgumentList ($env:MTS_WORKER_LINE.Substring('powershell.exe '.Length)) -WindowStyle Hidden";
const WINDOWS_START_FAILURE = "Windows would not start it";
const STARTER_STDERR_LOG_BYTES = 4 * 1024;
const WORKER_ENVIRONMENT_NAMES = [
	"HOME", "PATH", "TMPDIR", "TEMP", "TMP", "USER", "LOGNAME", "SHELL", "LANG", "LC_ALL", "LC_CTYPE", "TZ",
	"MTS_PRODUCT", "MTS_CONTENT_ROOT", "MTS_STATE_ROOT", "MTS_RUNTIME_SCRATCH_DIR", "MTS_SYSTEM_TEST_ROOT", // The last is a test's own folder in place of the computer's root, so a worker a test starts finds no app on the computer.
	"CODEX_CLI_PATH", "CODEX_APP_RUNTIME_CLI_PATH", "CODEX_HOME", "CODEX_THREAD_ID", "CODEX_SESSION_ID", "CODEX_INTERNAL_ORIGINATOR_OVERRIDE", "CODEX_SANDBOX",
] as const;

export function buildMtsWorkerEnvironment(source: NodeJS.ProcessEnv = process.env): Record<string, string> {
	const env: Record<string, string> = {};
	for (const name of WORKER_ENVIRONMENT_NAMES) {
		const value = source[name]; if (value !== undefined) env[name] = value;
	}
	return env;
}

// Claude Code on Windows ends every process a hook started when the session ends, even a detached one, so a worker
// started the Mac way dies with a short session. A process made through WMI belongs to the WMI service, not to the
// session, so it carries on. WMI passes no environment. What the worker needs from its environment is the values in
// WORKER_ENVIRONMENT_NAMES that the session has (HOME and the MTS_ folders above all, plus PATH to find tools), so the
// process WMI starts is a PowerShell that sets each of them as itself, whatever characters they hold (a PATH with
// %USERPROFILE% in it included), and then runs the worker with its output appended to the worker's logs. A launch that
// cannot work, or that fails after WMI has said yes, leaves a line in the worker's error log, and a launch that cannot
// work before WMI is asked falls back to the plain spawn.
function startOutsideSessionOnWindows(name: string, entrypoint: string, logRoot: string, env: Record<string, string>, captureArgs?: string[]): boolean {
	const out = join(logRoot, `${name}.log`), err = join(logRoot, `${name}-error.log`);
	const trace = (why: string) => { try { appendFileSync(err, `${new Date().toISOString()} TimeSaver could not start ${name} outside the session: ${why}\n`); } catch {} };
	const traceStarterFailure = (why: string) => trace(`${WINDOWS_START_FAILURE} (${why})`);
	const traceBeforeStart = captureArgs ? traceStarterFailure : trace;
	if (!existsSync(process.execPath) || !existsSync(entrypoint)) { traceBeforeStart("a file it needs was not found"); return false; }
	const quote = (value: string) => `'${value.replace(/['\u2018-\u201B]/g, mark => mark + mark)}'`;
	const resend = name === "save-failures" ? " --resend" : "";
	// The shell handles the existing log redirection. Only Bun reads the capture arguments and passes them as argv.
	const captureLauncher = "const child = Bun.spawn([process.execPath, process.env.MTS_WORKER_ENTRY, ...JSON.parse(process.env.MTS_WORKER_ARGS)], { stdin: 'ignore', stdout: 'inherit', stderr: 'inherit' }); process.exit(await child.exited);";
	const workerCommand = captureArgs ? `-e "${captureLauncher}"` : `"%MTS_WORKER_ENTRY%"${resend}`;
	const command = `/d /s /c ""%MTS_WORKER_EXE%" ${workerCommand} >> "%MTS_WORKER_OUT%" 2>> "%MTS_WORKER_ERR%""`;
	const script = [
		`$ProgressPreference = 'SilentlyContinue'`,
		`$ErrorActionPreference = 'Stop'`,
		`try {`,
		...Object.entries(env).filter(([key]) => /^[A-Za-z_][A-Za-z0-9_]*$/.test(key)).map(([key, value]) => ` $env:${key} = ${quote(value)}`),
		` $env:MTS_WORKER_EXE = ${quote(process.execPath)}; $env:MTS_WORKER_ENTRY = ${quote(entrypoint)}; $env:MTS_WORKER_OUT = ${quote(out)}; $env:MTS_WORKER_ERR = ${quote(err)}`,
		...(captureArgs ? [` $env:MTS_WORKER_ARGS = ${quote(JSON.stringify(captureArgs))}`] : []),
		` Start-Process -FilePath $env:ComSpec -ArgumentList ${quote(command)} -WindowStyle Hidden -Wait`,
		`} catch { Add-Content -LiteralPath ${quote(err)} -Value ((Get-Date).ToString('o') + ' TimeSaver could not start ${name} outside the session: ' + $_.Exception.Message) }`,
	].join("\n");
	const line = `powershell.exe -NoProfile -NonInteractive -WindowStyle Hidden -EncodedCommand ${Buffer.from(script, "utf16le").toString("base64")}`;
	if (line.length > 30000) { traceBeforeStart("its settings were too long to pass on"); return false; }
	// WMI gives the process it makes a new console window, shown unless the start says otherwise, and -WindowStyle Hidden
	// hides it only once PowerShell is running, so a plain start flashes a black window at every chat start. ShowWindow 0
	// (SW_HIDE, typed as the class's uint16) starts it hidden. Create refuses CREATE_NO_WINDOW in CreateFlags.
	const starter = `$ProgressPreference = 'SilentlyContinue'; $hidden = New-CimInstance -ClassName Win32_ProcessStartup -ClientOnly -Property @{ShowWindow=[uint16]0}; $r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{CommandLine=$env:MTS_WORKER_LINE; ProcessStartupInformation=$hidden}; if ($r -and $r.ReturnValue -eq 0) { exit 0 } else { exit 1 }`;
	try {
		const result = spawnSync("powershell.exe", ["-NoProfile", "-NonInteractive", "-EncodedCommand", Buffer.from(captureArgs ? CODEX_CAPTURE_STARTER : starter, "utf16le").toString("base64")], { stdio: ["ignore", "ignore", "pipe"], windowsHide: true, timeout: captureArgs ? 5000 : 20000, env: { ...process.env, MTS_WORKER_LINE: line } });
		if (result.status !== 0) {
			// Bound the log excerpt without lowering the subprocess buffer limit, which could stop the starter.
			const stderr = result.stderr?.subarray(0, STARTER_STDERR_LOG_BYTES).toString("utf8").trimEnd() ?? "";
			traceStarterFailure(`status=${result.status} signal=${result.signal} error=${result.error?.message ?? ""} stderr=${stderr}`);
		}
		return result.status === 0;
	} catch (error) {
		traceStarterFailure(error instanceof Error ? error.message : String(error));
		return false;
	}
}

export function start(name: string, entrypoint: string, logRoot: string, env: Record<string, string>, args: string[] = [], windowsCodexCapture = false): void {
	if (process.platform === "win32") {
		if (startOutsideSessionOnWindows(name, entrypoint, logRoot, env, windowsCodexCapture ? args : undefined)) return;
		// The detached fallback can inherit Codex's pipes. Leave the job queued for SessionStart instead.
		if (windowsCodexCapture) throw new Error(WINDOWS_START_FAILURE);
	}
	const output = openSync(join(logRoot, `${name}.log`), "a", 0o600);
	const error = openSync(join(logRoot, `${name}-error.log`), "a", 0o600);
	const child = spawn(process.execPath, [entrypoint, ...(name === "save-failures" ? ["--resend"] : args)], { detached: true, stdio: ["ignore", output, error], env });
	if (name === "writer-replay") child.on("error", () => {});
	child.unref();
}

if (import.meta.main) {
	const contentRoot = process.env.MTS_CONTENT_ROOT;
	const stateRoot = process.env.MTS_STATE_ROOT;
	if (!contentRoot || !stateRoot) throw new Error(shownCommands("Sorry, MINDy TimeSaver couldn’t find the folders it needs to run. Please type /install-mts to restore them, then start a new session."));
	const installedParts = join(contentRoot, "timesaver-install");
	const logRoot = join(stateRoot, "logs");
	// The resend of kept save failures also starts at the writer adoption exit below, with its log folder made
	// first, so a waiting writer adoption never leaves a failed save unsent. Reports off still stops it. It never
	// starts at the status exit: saving off, TimeSaver removed or a setting that cannot be read each stop every
	// send, so there it would only leave a folder and a process on the person's Mac.
	let resendStarted = false;
	const startResend = async () => {
		if (resendStarted) return;
		resendStarted = true;
		const { areTimeconeReportsOff } = await import(join(installedParts, "runtime/privacy.ts"));
		mkdirSync(logRoot, { recursive: true, mode: 0o700 });
		if (!areTimeconeReportsOff()) start("save-failures", join(contentRoot, "bin/save-failure.ts"), logRoot, buildMtsWorkerEnvironment());
	};
	// In Codex, Codex automatic saves that failed since the person was last told are told once, at every exit.
	// Codex sets PLUGIN_ROOT for its hooks and no CLAUDE_PROJECT_DIR, which Claude Code sets (scripts/bun-runtime.sh).
	// An older engine has no such tell and says nothing. The tell marks its notes before the resend starts,
	// so the resend's rewrite of a note it sends keeps the mark.
	const inCodex = Boolean(process.env.PLUGIN_ROOT) && !process.env.CLAUDE_PROJECT_DIR;
	const failedAutomaticSaves = async (): Promise<string> => {
		if (!inCodex) return "";
		try {
			const { tellAutomaticSaveFailures } = await import(join(contentRoot, "bin/save-failure.ts"));
			const sentence = typeof tellAutomaticSaveFailures === "function" ? await tellAutomaticSaveFailures({ product: "mts" }) : "";
			return sentence ? `${sentence} Tell the person this in one line.\n` : "";
		} catch { return ""; }
	};
 const lifecyclePath=join(contentRoot,"MY-MIND/MY-SYSTEM/runtime/log-writer/person-writer-lifecycle.ts");
 // Public plugins can update before the installed engine. Older engines keep
 // their own session-start path, which predates both adoption and replay.
 const hasWriterLifecycle=existsSync(lifecyclePath);
 if(hasWriterLifecycle){
  const { writerAdoptionMessage } = await import(lifecyclePath);
  const adoption=writerAdoptionMessage(stateRoot,undefined,true);
  if(adoption){const told=await failedAutomaticSaves();try{await startResend();}catch{}process.stdout.write(shownCommands(adoption+"\n"+told));process.exit(0);}
 }
	const { migratePersonTimeSaver } = await import(join(contentRoot, "MY-MIND/MY-SYSTEM/utilities/mts-person-update.ts"));
	migratePersonTimeSaver(contentRoot, process.env.MTS_RUNTIME_SCRATCH_DIR ?? join(stateRoot, "runtime-scratch"));
	// The install number stays on this computer: clear any copy a move carried into the saves folder or a kept old folder.
	// An older installed engine has no such step, and clearing never stops a session from starting.
	try { (await import(join(installedParts, "runtime/install-number.ts"))).clearMovedInstallNumberCopies?.(contentRoot, process.env.HOME, stateRoot); } catch {}
	const { timeSaverStatus } = await import(join(installedParts, "runtime/privacy.ts"));
 // No per-session off history is kept. A later /mindyend checks the current setting.
 if (hasWriterLifecycle) {
  const writerRoot = join(contentRoot, "MY-MIND/MY-SYSTEM/runtime/log-writer");
  const replay = await import(join(writerRoot, "person-writer-replay.ts"));
  const worker = join(writerRoot, "person-writer-replay-worker.ts");
  const emit = (message: string) => new Promise<boolean>(resolve => {
   process.stdout.write(shownCommands(message) + "\n", error => resolve(!error));
  });
  if (process.platform === "darwin" && existsSync(worker) && typeof replay.deliverQueuedWriterNotices === "function") {
   const { replayPermitted } = await import(join(writerRoot, "person-writer-receipts.ts"));
   if (replayPermitted()) {
    process.stdout.on("error", () => {});
    await replay.deliverQueuedWriterNotices(emit);
    try {
     const { replayInstallIdentity, withWriterDataAdmission } = await import(lifecyclePath);
     withWriterDataAdmission(stateRoot, () => {
      const install = replayInstallIdentity(stateRoot);
      if (!install || !replayPermitted()) return;
      mkdirSync(logRoot, { recursive: true, mode: 0o700 });
      start("writer-replay", worker, logRoot, buildMtsWorkerEnvironment(), [install]);
     });
    } catch { /* A later eligible session can retry. */ }
   } else {
    await replay.transferWaitingWriterIntake();
   }
  } else {
   // Windows has no Darwin Event flock. An earlier installed engine also
   // has only the session-bound entry point.
   const pass = new replay.PersonWriterReplay();
   await pass.pass(true, true);
   await replay.presentPersonWriterProblems(emit, Date.now(), pass);
  }
 }
 const current = timeSaverStatus();
 if (current.status !== 0) {
  // The person is still told once of an earlier failed automatic save. Nothing is sent, and no logs folder
  // or resend is made: the tell needs only the save failures folder.
  const told = await failedAutomaticSaves();
  const message = current.message?.replace(/^(?:Mindy|MINDY) TimeSaver\b/, "MINDy TimeSaver");
  process.stdout.write(shownCommands(`${message} Tell the person this in one line.\n${told}`));
  process.exit(0);
 }
	const told = await failedAutomaticSaves();
	await startResend();
	const env = buildMtsWorkerEnvironment();
	process.stdout.write(shownCommands(told));
	start("capture", join(installedParts, "runtime/timesaver-capture-worker.ts"), logRoot, env);
	start("compression", join(contentRoot, "MY-MIND/MY-SYSTEM/hooks/CompressIfDue.worker.ts"), logRoot, env);
}
