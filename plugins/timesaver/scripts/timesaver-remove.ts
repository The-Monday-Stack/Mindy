// Start with the installed Bun, before the engine removes that executable.
// All cleanup code and built-in imports are loaded before invoking removal.
import { lstatSync, readFileSync, readdirSync, rmSync, rmdirSync, writeFileSync } from "node:fs";
import { dirname, join, resolve, sep } from "node:path";
import { isAbsolute } from "node:path";
import { shownCommands } from "./shown-commands";

function info(path: string) {
 try { return lstatSync(path); }
 catch (error) { if ((error as NodeJS.ErrnoException).code === "ENOENT") return undefined; throw error; }
}
function noLinkedParents(path: string): void {
 for (let parent = dirname(path); ; parent = dirname(parent)) {
  const entry = info(parent);
  if (entry && (entry.isSymbolicLink() || !entry.isDirectory())) throw new Error(`TIMESAVER_CLEANUP_UNSAFE_PARENT: ${parent}`);
  if (parent === dirname(parent)) return;
 }
}
function emptyDirectory(path: string, owned: boolean): void {
 noLinkedParents(path);
 const entry = info(path);
 if (!entry || entry.isSymbolicLink() || !entry.isDirectory()) return;
 const names = readdirSync(path);
 if (owned && names.length === 1 && names[0] === ".DS_Store" && info(join(path, ".DS_Store"))?.isFile()) rmSync(join(path, ".DS_Store"));
 try { rmdirSync(path); }
 catch (error) { if (!["ENOENT", "ENOTEMPTY", "EEXIST"].includes((error as NodeJS.ErrnoException).code!)) throw error; }
}

// Preserve every byte outside our complete hook-approval tables. Compare the
// parsed result too, so a header inside a multiline TOML string cannot qualify.
function withoutHookApprovals(before: string): string {
 const expected = Bun.TOML.parse(before) as any;
 const owned = /^(?:timesaver@(?:mindy|mindy-memory)|mindy-timesaver-access@mindy):hooks\/hooks-codex\.json:(?:pre_compact|session_start):\d+:\d+$/;
 for (const key of Object.keys(expected.hooks?.state ?? {})) if (owned.test(key)) delete expected.hooks.state[key];
 const lines = before.match(/[^\n]*\n|[^\n]+$/g) ?? [];
 let skipping = false;
 const kept: string[] = [];
 for (const line of lines) {
  if (/^\s*\[/.test(line)) {
   const header = line.trim().match(/^\[\s*hooks\s*\.\s*state\s*\.\s*("(?:[^"\\]|\\.)*"|'[^']*')\s*\]\s*(?:#.*)?$/);
   const key = header ? (header[1]!.startsWith('"') ? JSON.parse(header[1]!) : header[1]!.slice(1, -1)) : "";
   skipping = owned.test(key);
  }
  if (!skipping) kept.push(line);
 }
 const after = kept.join("");
 const actual = Bun.TOML.parse(after) as any;
 // TOML's implicit parent tables disappear when their last child is removed.
 function dropEmptyHookParents(value: any) {
  if (value.hooks?.state && !Object.keys(value.hooks.state).length) delete value.hooks.state;
  if (value.hooks && !Object.keys(value.hooks).length) delete value.hooks;
 }
 dropEmptyHookParents(expected); dropEmptyHookParents(actual);
 if (JSON.stringify(actual) !== JSON.stringify(expected)) throw new Error("TIMESAVER_CLEANUP_HOOK_TABLE_NOT_ISOLATED");
 return after;
}

// Only a record confirming removal can release the outcome held for Windows.
function removalFinished(removedPath: string): boolean {
 try {
  const record = JSON.parse(readFileSync(removedPath, "utf8"));
  return record.removed === true && record.incomplete === false;
 }
 catch { return false; }
}
// Windows only: wait a bounded time for the helper the engine started to finish its deletes.
function waitForRemovalToFinish(removedPath: string, seconds: number): boolean {
 for (let waited = 0; waited <= seconds * 4; waited++) {
  if (removalFinished(removedPath)) return true;
  Bun.sleepSync(250);
 }
 return false;
}

const REMOVAL_NOT_CONFIRMED = "Sorry, TimeSaver couldn’t confirm that removal finished. Team MINDy can help you check what remains. Please leave the remaining files where they are. Go to https://install.mindy.build/help and follow the instructions there. Sorry this has left you with more to do.";
class RemovalRefusal extends Error {}

function run(): void {
 const mode = process.argv[2];
 if (mode !== "keep" && mode !== "delete") throw new RemovalRefusal("Do you want to keep your saved sessions or delete them?");
 const windows = process.platform === "win32";
 const windowsLauncher = windows ? require("../hooks/codex-windows") as typeof import("../hooks/codex-windows") : undefined;
 if (windowsLauncher) {
  const home = windowsLauncher.resolveWindowsHome();
  if (!home) throw new RemovalRefusal(windowsLauncher.HOME_MISSING);
  process.env.HOME = home;
  process.env.MTS_STATE_ROOT = resolve(process.env.MTS_STATE_ROOT || join(home, ".timesaver"));
 }
 if (!process.env.HOME) throw new Error("TIMESAVER_CLEANUP_HOME_MISSING");
 const home = resolve(process.env.HOME), stateRoot = resolve(process.env.MTS_STATE_ROOT ?? join(home, ".timesaver"));
 const statePath = join(stateRoot, "install-state.json");
 noLinkedParents(statePath);
 if (info(statePath)?.isSymbolicLink()) throw new Error("TIMESAVER_CLEANUP_LINKED_STATE");
 const removedPath = join(stateRoot, "removed.json");
 const cleanupOnly = windows && process.argv[3] === "--windows-codex" && process.argv[4] === "--cleanup-only";
 if (cleanupOnly && info(statePath)) throw new RemovalRefusal(REMOVAL_NOT_CONFIRMED);
 if (windows) {
  const entry = info(removedPath);
  if (entry && !entry.isFile()) throw new RemovalRefusal(REMOVAL_NOT_CONFIRMED);
  const transaction = info(join(stateRoot, "remove-transaction.json"));
  if (transaction && !transaction.isFile()) throw new RemovalRefusal(REMOVAL_NOT_CONFIRMED);
  if (!transaction && entry) {
   let record;
   try { record = JSON.parse(readFileSync(removedPath, "utf8")); }
   catch { throw new RemovalRefusal(REMOVAL_NOT_CONFIRMED); }
   if (record?.removed !== true || (Object.hasOwn(record, "incomplete") && record.incomplete !== false)) {
    // Use the previous removal's recorded wording when available.
    const unfinished = record?.removed === false || record?.incomplete === true;
    throw new RemovalRefusal(unfinished && typeof record?.help?.cleanup === "string" && record.help.cleanup || REMOVAL_NOT_CONFIRMED);
   }
  }
 }
 // A finish script left by an earlier removal is never run by this one.
 if (process.platform === "win32") for (const name of readdirSync(dirname(stateRoot))) if (/^\.timesaver-finish(-[0-9a-f-]{36})?\.ps1$/.test(name)) { try { rmSync(join(dirname(stateRoot), name), { force: true }); } catch { /* a folder with that name is not ours to delete, and nothing runs it */ } }
 const interrupted=join(stateRoot,"remove-transaction.json");
 noLinkedParents(interrupted);
 if(info(interrupted)){
  if(info(interrupted)?.isSymbolicLink())throw new Error("TIMESAVER_CLEANUP_LINKED_STATE");
  const change=JSON.parse(readFileSync(interrupted,"utf8"));
  // Mike approved, 15 November 2026 (Event 4295154).
  throw new RemovalRefusal(typeof change.help?.failed==="string"?change.help.failed:REMOVAL_NOT_CONFIRMED);
 }

 const retry = !info(statePath);
 if (cleanupOnly && !retry) throw new RemovalRefusal(REMOVAL_NOT_CONFIRMED);
 if (retry && (!info(removedPath) || info(removedPath)?.isSymbolicLink() || JSON.parse(readFileSync(removedPath, "utf8")).removed !== true)) {
  throw new RemovalRefusal("Sorry, MINDy TimeSaver isn’t fully set up on this computer. Please type /install-mts to finish setup, then try again.");
 }
 // An earlier removal has no install record. Never run the engine again or
 // apply the new answer to kept saves. Only prune known plugin remnants.
 const keptPath = join(stateRoot, "kept-saves.json");
 noLinkedParents(keptPath);
 if (info(keptPath)?.isSymbolicLink()) throw new Error("TIMESAVER_CLEANUP_LINKED_STATE");
 const kept = retry && info(keptPath) ? JSON.parse(readFileSync(keptPath, "utf8")) : undefined;
 const state = retry ? { contentRoot: kept?.contentRoot ?? join(home, "timesaver"), managedPaths: [] } : JSON.parse(readFileSync(statePath, "utf8"));
 // The engine validates the install snapshot before deleting. A cleanup-only
 // retry has no engine, so check its kept-folder record here.
 if (retry && kept && (kept.product !== "mts" || typeof kept.contentRoot !== "string" || !(windows ? isAbsolute(kept.contentRoot) : kept.contentRoot.startsWith("/")))) throw new Error("TIMESAVER_CLEANUP_INVALID_KEPT_SAVES");
 const content = resolve(state.contentRoot);
 if (retry) {
  if (content === home || content === dirname(content) || content === stateRoot || content.startsWith(stateRoot + sep) || stateRoot.startsWith(content + sep)) throw new Error("TIMESAVER_CLEANUP_INVALID_CONTENT_ROOT");
  if (kept) {
   const marker = join(content, "timesaver.json");
   noLinkedParents(marker);
   if (info(marker)?.isSymbolicLink()) throw new Error("TIMESAVER_CLEANUP_LINKED_STATE");
   const value = JSON.parse(readFileSync(marker, "utf8"));
   if (value.product !== "mts" || value.format !== "mts.connected-folder.v1") throw new Error("TIMESAVER_CLEANUP_INVALID_KEPT_SAVES");
  }
 }
 const targets = [join(content, ".timesaver/settings.local.json"), join(stateRoot, "codex-hooks-ran")];
 const empty = new Set<string>([join(content, ".timesaver"), join(content, "MY-MIND/MY-PERCEPTION"), join(content, "MY-MIND"), ...((retry ? !kept : mode === "delete") ? [content] : [])]);
 if (retry) {
  // Old engines removed their files but left the surrounding folders.
  function collectEmpty(folder: string): void {
   noLinkedParents(folder);
   const entry = info(folder);
   if (!entry?.isDirectory() || entry.isSymbolicLink()) return;
   empty.add(folder);
   for (const name of readdirSync(folder)) if (info(join(folder, name))?.isDirectory()) collectEmpty(join(folder, name));
  }
  for (const relative of ["bin", "timesaver-install", "MY-MIND/MY-SYSTEM"]) collectEmpty(join(content, relative));
 }
 for (const relative of state.managedPaths) {
  let parent = dirname(resolve(content, relative));
  while (parent.startsWith(content + sep)) { empty.add(parent); parent = dirname(parent); }
 }
 for (const app of [".claude", ".codex"]) for (const market of ["mindy", "mindy-memory", "timesaver-marketplace", "timesaver"]) {
  const parent = join(home, app, "plugins/cache", market);
  for (const plugin of ["timesaver", "mindy-timesaver-access"]) targets.push(join(parent, plugin));
  empty.add(parent);
 }
 for (const id of ["timesaver-mindy", "timesaver-inline", "timesaver-synced", "mindy-timesaver-access-synced"]) targets.push(join(home, ".claude/plugins/data", id));
 const synced = join(home, ".claude/plugins/synced");
 noLinkedParents(join(synced, "entry"));
 if (info(synced)?.isDirectory()) for (const id of readdirSync(synced)) {
  const account = join(synced, id);
  if (info(account)?.isSymbolicLink() || !info(account)?.isDirectory()) continue;
  // Leave Claude Code's manifest, marketplace and sync-round records alone.
  for (const name of readdirSync(account)) {
   const match = name.match(/^((?:timesaver|mindy-timesaver-access)(?:~g[0-9]+)?)(?:\.meta\.json)?$/);
   if (!match) continue;
   const plugin = join(account, match[1]!), meta = plugin + ".meta.json";
   try {
    if (!info(meta)?.isFile() || info(meta)?.isSymbolicLink()) continue;
    if (JSON.parse(readFileSync(meta, "utf8")).marketplace_name?.toLowerCase() === "mindy") targets.push(plugin, meta);
   } catch { /* An unconfirmed copy belongs to the app, not to this cleanup. */ }
  }
 }
 const memories = join(home, "Library/Application Support/MINDY/memories");
 empty.add(memories); empty.add(dirname(memories));
 const config = join(home, ".codex/config.toml");
 for (const path of [...targets, ...empty, config]) noLinkedParents(path);
 if (info(config)?.isSymbolicLink()) throw new Error("TIMESAVER_CLEANUP_LINKED_CONFIG");
 const configBefore = info(config) ? readFileSync(config, "utf8") : undefined;
 const configAfter = configBefore === undefined ? undefined : withoutHookApprovals(configBefore);
 const removed = retry ? undefined : windowsLauncher
  ? runWindowsEngine(windowsLauncher)
  : Bun.spawnSync(["/bin/sh", join(import.meta.dir, "bun-runtime.sh"), "timesaver-install/runtime/remove.ts", mode], { stdout: "pipe", stderr: "pipe" });
 function runWindowsEngine(launcher: typeof import("../hooks/codex-windows")) {
  const root = launcher.prepareCommandEnvironment();
  if (!root) process.exit(1);
  const engine = join(root, "timesaver-install/runtime/remove.ts");
  if (!info(engine)?.isFile()) throw new RemovalRefusal(launcher.SETUP_MISSING);
  const result = launcher.runInstalledCommand([engine, mode], stateRoot, "pipe");
  if (result.exitCode !== 0 && !result.stdout.length && !result.stderr.length) throw new RemovalRefusal(REMOVAL_NOT_CONFIRMED);
  return result;
 }
 if (removed && removed.exitCode !== 0) {
  process.stdout.write(removed.stdout); process.stderr.write(removed.stderr); process.exit(removed.exitCode || 1);
 }
 // Once the marker confirms removal, cleanup cannot change that outcome.
 if (info(removedPath)?.isSymbolicLink() || JSON.parse(readFileSync(removedPath, "utf8")).removed !== true) throw new Error("TIMESAVER_CLEANUP_REMOVAL_NOT_CONFIRMED");
 let cleanupComplete = true;
 function bestEffort(action: () => void): void {
  try { action(); }
  catch (error) { cleanupComplete = false; process.stderr.write(`TIMESAVER_CLEANUP: ${(error as Error).message}\n`); }
 }
 // On Windows the engine can hand its last deletes to a helper that runs after it exits. Its "removed" outcome is not
 // shown until the PC holds what that sentence says, so it is held back here and shown once the removal record is complete.
 const holdOutcome = process.platform === "win32" && !!removed && !removalFinished(removedPath);
 if (removed) { if (!holdOutcome) process.stdout.write(removed.stdout); process.stderr.write(removed.stderr); }
 // The app's plugin manager may have edited config during removal. Re-read it
// now and remove only our approvals from that current version.
 bestEffort(() => {
 if (configAfter !== undefined && info(config)) {
  noLinkedParents(config);
  if (info(config)?.isSymbolicLink()) throw new Error("TIMESAVER_CLEANUP_LINKED_CONFIG");
  const current = readFileSync(config, "utf8"), cleaned = withoutHookApprovals(current);
  if (cleaned !== current) writeFileSync(config, cleaned);
 }
 });
 for (const path of new Set(targets)) bestEffort(() => { noLinkedParents(path); rmSync(path, { recursive: true, force: true }); });
 for (const path of [...empty].sort((a, b) => b.split(sep).length - a.split(sep).length)) bestEffort(() => emptyDirectory(path, path === content || path.startsWith(content + sep) || path === memories || path === dirname(memories)));
 if (holdOutcome && removed) {
  // Where the engine could not have the system start its deletes (an ordinary user signed in over the network), it left them as a script
  // beside the setup folder. This command stays running, so it runs that script now, on the copy of Bun it is running on.
  // Only the script the current removal record names, and only by the name a removal gives it.
  let named = "";
  try { named = String(JSON.parse(readFileSync(join(stateRoot, "remove-transaction.json"), "utf8")).finishScript ?? ""); } catch {}
  const handed = join(dirname(stateRoot), /^\.timesaver-finish-[0-9a-f-]{36}\.ps1$/.test(named) ? named : "none");
  if (!removalFinished(removedPath) && info(handed)?.isFile()) Bun.spawnSync([join(process.env.SystemRoot ?? "C:\\Windows", "System32", "WindowsPowerShell", "v1.0", "powershell.exe"), "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File", handed], { stdout: "ignore", stderr: "ignore", timeout: 120000 });
  if (waitForRemovalToFinish(removedPath, 60)) process.stdout.write(removed.stdout);
  else {
   // The helper has not finished: show the unfinished-removal sentence the removal record carries, never "removed".
   cleanupComplete = false;
   let unfinished = "";
   try {
    const record = JSON.parse(readFileSync(removedPath, "utf8"));
    if (record.removed === false || record.incomplete === true) unfinished = record.help?.cleanup ?? "";
   } catch {}
   if (!unfinished) { try { unfinished = JSON.parse(readFileSync(join(stateRoot, "remove-transaction.json"), "utf8")).help?.cleanup ?? ""; } catch {} }
   process.stdout.write(String(removed.stdout).split("\n")[0] + "\n" + shownCommands(unfinished || REMOVAL_NOT_CONFIRMED) + "\n");
   process.stderr.write("TIMESAVER_CLEANUP_INCOMPLETE\n");
   process.exit(1);
  }
 }
 // Path-free, internal result for the skill's conditional closing sentence.
 process.stderr.write(cleanupComplete ? "TIMESAVER_CLEANUP_COMPLETE\n" : "TIMESAVER_CLEANUP_INCOMPLETE\n");
 if (retry) process.stdout.write(cleanupComplete
  ? "MINDy TimeSaver was already removed from this computer, and I've now cleared what it left behind.\n"
  : "MINDy TimeSaver was already removed from this computer.\n");
}
try { run(); }
catch (error) {
 const message = process.platform === "win32" && !(error instanceof RemovalRefusal) ? REMOVAL_NOT_CONFIRMED : (error as Error).message;
 process.stderr.write(`${shownCommands(message)}\n`);
 process.exit(1);
}
