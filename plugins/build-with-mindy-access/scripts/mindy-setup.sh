#!/bin/sh
set -eu

# How a member starts MINDY, in every message below that says so: /install-bwm in Claude Code, and $install-bwm in
# the ChatGPT app, where MINDY members use Codex and $ lists the skills. Both forms are written here and nowhere else in this
# script, so a different form is one edit. The /install-bwm skill repeats the no-code message in both forms,
# and a test holds them the same.
#
# Claude Code marks the commands it runs with CLAUDECODE, CLAUDE_CODE_SESSION_ID or CLAUDE_SESSION_ID. The ChatGPT app starts Codex with
# CODEX_INTERNAL_ORIGINATOR_OVERRIDE (the app's name for itself) and CODEX_CLI_PATH (its own copy of
# codex), and Codex marks the commands it runs with CODEX_THREAD_ID, or CODEX_SANDBOX and
# CODEX_SANDBOX_NETWORK_DISABLED when it runs them in its sandbox. Members use Codex only in the
# ChatGPT app, so any of the Codex marks means the app.
start_mindy_in_claude_code='type /install-bwm'
start_mindy_in_the_chatgpt_app='type $install-bwm'
start_mindy=$start_mindy_in_claude_code
shows_dollar=false
if [ -z "${CLAUDECODE:-}${CLAUDE_CODE_SESSION_ID:-}${CLAUDE_SESSION_ID:-}" ] && [ -n "${CODEX_INTERNAL_ORIGINATOR_OVERRIDE:-}${CODEX_CLI_PATH:-}${CODEX_THREAD_ID:-}${CODEX_SANDBOX:-}${CODEX_SANDBOX_NETWORK_DISABLED:-}" ]; then
	shows_dollar=true
fi
# The app setup was started for is surer than the marks, as in mindy-setup-windows.ps1.
case " $* " in *' --app codex '*) shows_dollar=true ;; *' --app claude-code '*) shows_dollar=false ;; esac
if [ "$shows_dollar" = true ]; then start_mindy=$start_mindy_in_the_chatgpt_app; fi
start_mindy_capital="$(printf '%s' "$start_mindy" | cut -c 1 | tr '[:lower:]' '[:upper:]')$(printf '%s' "$start_mindy" | cut -c 2-)"
# Every other MINDy command a message names reaches the person as their app starts it, as commandsForTheApp
# does in MY-MIND/MY-SYSTEM/utilities/commands-for-the-app.ts: $ in the ChatGPT app, and as written in
# Claude Code or when the app is not known. It reads what is said on its input. The stop notes and what
# goes to Team MINDy keep the words as written. commands-for-the-app.test.ts holds this filter to that file.
for_the_app() {
	if [ "$shows_dollar" = true ]; then LC_ALL=C /usr/bin/sed -E -e ':a' -e 's#(^|[^A-Za-z0-9_.~/\:=$-])/(myreportsoff|mybackupmap|myreportson|install-bwm|install-mts|mydiagnose|mylandmark|mindysetup|mybotport|myexplain|myoptions|mysquashy|mindyteam|mybackup|mysearch|chatpath|myjoe90|myskill|bwmteam|myarea|mykeys|myload|mymind|mynext|mysave|my101|myaim|myarc|myend|mymap|my)([^A-Za-z0-9_/\.-]|\.[^A-Za-z0-9_]|\.$|$)#\1$\2\3#' -e 'ta'; else cat; fi
}

# A stop message confirms receipt only when the server says it received the report (decision 4838892).
details_received="We've been sent the details."
details_unconfirmed='We couldn’t receive the details.'
details_reports_off="Your reports are off, so we don't have the details."
fresh_setup_help="If you'd like help, ask in the BWM group."
reports_off_fresh_help="To tell us, ask in the BWM group or go to https://install.mindy.build/help"
reports_off_installed_help="To tell us, type /bwmteam or go to https://install.mindy.build/help"
no_code_message="This needs your MINDy access code, which came in the message with your install steps. $start_mindy_capital, a space and your code, all on one line."
not_issued_message="Sorry, setup couldn’t use that code. It looks like a MINDy TimeSaver code, and the two products use different codes. Nothing was installed. $start_mindy_capital with your Build With MINDy access code, please."
temporary_file_opening='Sorry, setup couldn’t make a temporary file on your Mac, so this run stopped before installing Build With MINDy.'
temporary_file_retry="Please start a new chat and $start_mindy with your Build With MINDy access code. If setup still stops, please message the BWM group for help."
temporary_file_message="$temporary_file_opening $temporary_file_retry"
late_temporary_file_message="Sorry, setup couldn’t finish because it couldn’t make a temporary file on your Mac. Build With MINDy’s files are in your mindy folder. Please start a new chat and $start_mindy with your Build With MINDy access code. If you’re offered a choice, choose Repair MINDy. If setup still stops, please message the BWM group for help."
not_active_message="Sorry, this access code is no longer active, so setup couldn’t install Build With MINDy. $details_received If you have a newer code, please $start_mindy with it. Otherwise, message the BWM group and let us know."
different_code_message="Sorry, this computer already has a different MINDy access code saved. MINDy uses one code per computer. $details_received $start_mindy_capital with the earlier code, please. If you can’t find it, message the BWM group for help."
unsigned_message="Sorry, setup stopped before installing anything because it couldn’t verify the signature on this MINDy release. $details_received Please check that you’re on your usual internet connection, then $start_mindy with your access code again."
too_many_message="Sorry, MINDy’s setup server is pausing requests from this connection after too many attempts in one minute. Please wait a minute, then $start_mindy with your access code again."
unreachable_message="Sorry, setup couldn’t reach MINDy’s setup server, so we couldn’t receive the details. Please check that you’re online, then $start_mindy with your access code again."
# The three causes above that say we have the details, for when their details did not reach us: the
# same fixed words for the cause, an ending that says we did not receive the details, and the next step
# that fits the cause. A code that is no longer active cannot work on a retry, so that member is told
# to message us in the group, as the different-code stop does, instead of being told to try again.
not_active_unsent_message="Sorry, this access code is no longer active, so setup couldn’t install Build With MINDy. We couldn’t receive the details. Please message the BWM group and tell us what happened."
different_code_unsent_message="Sorry, this computer already has a different MINDy access code saved. MINDy uses one code per computer. We couldn’t receive the details. $start_mindy_capital with the earlier code, please. If you can’t find it, message the BWM group for help."
unsigned_unsent_message="Sorry, setup stopped before installing anything because it couldn’t verify the signature on this MINDy release. We couldn’t receive the details. Please check that you’re on your usual internet connection, then $start_mindy with your access code again."
not_active_reports_off_message="Sorry, this access code is no longer active, so setup couldn’t install Build With MINDy. $details_reports_off If you have a newer code, please $start_mindy with it. Otherwise, message the BWM group and let us know."
different_code_reports_off_message="Sorry, this computer already has a different MINDy access code saved. MINDy uses one code per computer. $details_reports_off $start_mindy_capital with the earlier code, please. If you can’t find it, message the BWM group for help."
unsigned_reports_off_message="Sorry, setup stopped before installing anything because it couldn’t verify the signature on this MINDy release. $details_reports_off Please check that you’re on your usual internet connection, then $start_mindy with your access code again."
# Any other stop is setup's own sentence for the step, "Setup stopped while <step>.", then at most one
# line for a cause the member can fix, then one of these two endings. A tool's or the engine's own
# words are never shown (decision 2245384): they go only to the private stop note and the stop report.
details_sent_ending="$start_mindy_capital with your access code to try again, please."
details_not_taken_ending="Please check that you’re online, then $start_mindy with your access code to try again."
interrupted_message="Sorry, setup was interrupted. $start_mindy_capital with your access code to start again, please."
# The two causes a member can fix themselves, each said only when setup recognises it for certain
# (fixable_line below). No other cause adds a line.
no_space_line="There's no space left on this computer."
no_space_next='Free up some space first.'
no_internet_line="This computer isn't connected to the internet right now."
# An update that has too little room stops before it starts (stop_when_short_of_room below).
update_room_line="An update needs about 1 GB of free space on this computer, and there isn't enough."
same_step_sent_ending="$start_mindy_capital and choose the same step again, please."
same_step_not_taken_ending="Please check that you’re online, then $start_mindy and choose the same step again."
installed_help="If you'd like help, open your MINDy folder and type /bwmteam."

memory_first_message='Install MINDy TimeSaver first. Add MINDy TimeSaver where you add plugins, and type /install-mts. When it has finished, type /install-bwm with your Build With MINDy code again.'
chat_unreadable_message='Sorry, we couldn’t read your code from this chat. Please start a new chat and type /install-bwm with your code there.'
chat_reader_missing_message='Sorry, we couldn’t read your code because MINDy TimeSaver needs repairing. Please type /install-mts to repair TimeSaver, then try /install-bwm again.'
# A chosen update, repair or add-app step asks for the code alone: typing /install-bwm again would only
# bring back the already-installed sentence and the choice.
chosen_no_code_message='This needs your MINDy access code, which came in the message with your install steps. Type your code on its own and send it.'
chosen_not_a_code_message="Sorry, setup couldn’t use that code. Please copy the full MINDy access code from the message it came in and send it on its own."
# Use Git Bash's path conversion to enter the native setup before any Mac checks.
case "$(uname -s)" in
 MINGW*|MSYS*|CYGWIN*)
  windows_tools_missing() {
   printf '%s\n' "Sorry, setup couldn't start the Windows tools it needs. Reopen your app and try /install-bwm again. If setup still stops, ask in the BWM group." | for_the_app
   exit 1
  }
  win_system=$(/usr/bin/cygpath -u "${SYSTEMROOT:-C:\Windows}" 2>/dev/null) || windows_tools_missing
  win_script=$(/usr/bin/cygpath -aw "$(/usr/bin/dirname "$0")/mindy-setup-windows.ps1" 2>/dev/null) || windows_tools_missing
  win_openssl_path=
  for win_git_tools in /usr/bin /ucrt64/bin /clangarm64/bin /mingw64/bin /mingw32/bin; do
   if [ -f "$win_git_tools/openssl.exe" ]; then
    win_openssl_path="$win_git_tools/openssl.exe"
    break
   fi
  done
  [ -n "$win_openssl_path" ] || windows_tools_missing
  win_openssl=$(/usr/bin/cygpath -aw "$win_openssl_path" 2>/dev/null) || windows_tools_missing
  win_powershell="$win_system/System32/WindowsPowerShell/v1.0/powershell.exe"
  [ -f "$win_powershell" ] || windows_tools_missing
  MSYS2_ARG_CONV_EXCL='*' exec "$win_powershell" -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "$win_script" "$win_openssl" "$@"
  ;;
esac

# Three lines for the /install-bwm skill alone, which can't see the engine's word about our Codex hooks. It goes by them
# for the safety-check sentence and never relays them. A test holds them the same in the skill and on a PC.
codex_hooks_to_switch_on="MINDy's hooks are in place for Codex."
codex_hooks_need_nothing="MINDy's hooks for Codex need nothing from you."
codex_hooks_not_listed="MINDy has looked for its hooks in Codex."

# Keep the no-write checks here too for direct calls. The skill performs its own ordinary reads first.
setup_app=claude-code
if [ -z "${CLAUDECODE:-}${CLAUDE_CODE_SESSION_ID:-}${CLAUDE_SESSION_ID:-}" ] && [ -n "${CODEX_THREAD_ID:-}${CODEX_INTERNAL_ORIGINATOR_OVERRIDE:-}${CODEX_CLI_PATH:-}" ]; then setup_app=codex; fi
chosen_action=
previous_option=
for setup_option in "$@"; do
 case "$previous_option" in --app) setup_app=$setup_option ;; --chosen-action) chosen_action=$setup_option ;; esac
 [ "$setup_option" != --claude-local ] || { MINDY_CLAUDE_LOCAL=1; export MINDY_CLAUDE_LOCAL; }
 previous_option=$setup_option
done
client_root="${HOME:-}/mindy"
active="$client_root/.mindy/release-selection/active-release.json"
installed_version=
if [ -n "${HOME:-}" ]; then
 capture_registered=false
 for registration in "$HOME/Library/Application Support/MINDY/memories/"*.json; do
  if [ -f "$registration" ] && [ ! -L "$registration" ] && [ "$(/usr/bin/plutil -extract role raw -o - "$registration" 2>/dev/null)" = capture ]; then capture_registered=true; break; fi
 done
 [ "$capture_registered" = true ] || { printf '%s\n' "$memory_first_message" | for_the_app; exit 0; }
 if [ "${1:-}" = --code-from-chat ] || [ "$#" -eq 0 ]; then
  if [ -f "$active" ] && [ ! -L "$active" ]; then
   installed_version=$(/usr/bin/plutil -extract version raw -o - "$active" 2>/dev/null) || installed_version=
  fi
  if [ -n "$installed_version" ] && [ -z "$chosen_action" ]; then
   recorded_apps=$(/usr/bin/plutil -extract harnesses json -o - "$active" 2>/dev/null) || recorded_apps=
   if [ -z "$recorded_apps" ] || [ "$(/usr/bin/plutil -extract harnesses raw -o - "$active" 2>/dev/null)" = 0 ] || printf '%s' "$recorded_apps" | grep -q "\"$setup_app\""; then
    # No engine has asked Codex whether the click is still to come, so with a version that brings our hooks nothing is said about it.
    if [ "$setup_app" = codex ] && [ -f "$(/usr/bin/plutil -extract materializedReleaseDir raw -o - "$active" 2>/dev/null)/components/mindy-engine/mindy-install/codex-hooks-lay.ts" ]; then printf '%s\n' "$codex_hooks_need_nothing"; fi
    printf '%s\n' 'MINDy is already installed.'; exit 0
   fi
  fi
 fi
fi

active_materialized_release() {
 materialized=$(sed -n 's/^.*"materializedReleaseDir":"\([^"]*\)".*$/\1/p' "$active") || return "$?"
 case "$materialized" in
  "$client_root"/.mindy/system-releases/*) printf '%s\n' "$materialized" ;;
  *) printf '%s\n' 'MINDy installed folder has no verified active release' >&2; return 1 ;;
 esac
}
bundled_release_bun() {
 set -- "$1"/components/mindy-bun-runtime/*/bun
 [ "$#" -eq 1 ] && [ -f "$1" ] && [ ! -L "$1" ] && [ -x "$1" ] || {
  printf '%s\n' 'MINDy installed folder has no bundled runtime' >&2
  return 1
 }
 printf '%s\n' "$1"
}
bun_can_read_code() {
 [ -f "$1" ] && [ ! -L "$1" ] && [ -x "$1" ] || return 1
 BUN_RUNTIME_TRANSPILER_CACHE_PATH=0 "$1" -e 'process.exit(0)' >/dev/null 2>&1
}
installed_reader_bun() {
 reader_bun="$home/.mindy/bin/bun"
 if ! bun_can_read_code "$reader_bun"; then
  # A repair may need to read the code before it can restore the home Bun.
  [ -n "$installed_version" ] && [ -f "$active" ] && [ ! -L "$active" ] || return 1
  reader_release=$(active_materialized_release 2>/dev/null) || return 1
  reader_bun=$(bundled_release_bun "$reader_release" 2>/dev/null) || return 1
  bun_can_read_code "$reader_bun" || return 1
 fi
 printf '%s\n' "$reader_bun"
}
# The code stays in this process. Bun writes into command substitution, not a tool result or file.
code_from_current_chat() {
 if [ -z "$chosen_action" ] && [ -z "$installed_version" ]; then
  # Before the download there is no Build With Mindy Bun, and on a Mac the registration names no Bun.
  # First-install exception: this one assignment uses the installed memory's fixed Bun path.
  chat_bun="${HOME:-}/.timesaver/bin/bun"
  bun_can_read_code "$chat_bun" || return 3
 else
  chat_bun=$(installed_reader_bun) || return 1
 fi
 BUN_RUNTIME_TRANSPILER_CACHE_PATH=0 "$chat_bun" - "$@" <<'BWM_CURRENT_CHAT' 2>/dev/null
const fs = require('node:fs');
const path = require('node:path');
const env = process.env;
const fail = () => process.exit(1);
const fileInfo = file => { const s = fs.lstatSync(file); if (!s.isFile() || !(s.mode & 0o444)) throw new Error(); return s; };
function rows(file) {
 fileInfo(file);
 return fs.readFileSync(file, 'utf8').split(/\r?\n/).filter(line => line.trim()).map(line => {
  const row = JSON.parse(line);
  if (!row || typeof row !== 'object' || Array.isArray(row)) throw new Error();
  return row;
 });
}
function directories(folder) {
 try { return fs.readdirSync(folder, {withFileTypes:true}).filter(e => e.isDirectory()).map(e => path.join(folder, e.name)); }
 catch { return []; }
}
function sessionFiles(folder) {
 let entries;
 try { entries = fs.readdirSync(folder, {withFileTypes:true}); } catch { return []; }
 return entries.flatMap(e => e.isDirectory() ? sessionFiles(path.join(folder,e.name)) : e.isFile() && e.name.endsWith('.jsonl') ? [path.join(folder,e.name)] : []);
}
// A renamed transcript can still be identified from its first metadata row. Never read other chats' messages.
function metadata(file) {
 fileInfo(file);
 const fd = fs.openSync(file,'r');
 try {
  const bytes = Buffer.alloc(65536);
  const count = fs.readSync(fd,bytes,0,bytes.length,null);
  const newline = bytes.subarray(0,count).indexOf(10);
  if (newline < 0 && count === bytes.length) throw new Error();
  return JSON.parse(bytes.subarray(0,newline < 0 ? count : newline).toString('utf8'));
 } finally { fs.closeSync(fd); }
}
function contentText(content) {
 if (typeof content === 'string') return content;
 if (!Array.isArray(content)) return '';
 return content.filter(b => b && (b.type === 'text' || b.type === 'input_text') && typeof b.text === 'string').map(b => b.text).join('\n');
}
try {
 let app, session;
 const args = process.argv.slice(2);
 for (let i=0; i<args.length; i++) {
  if (args[i] === '--app' && !app) app=args[++i];
  else if (args[i] === '--session-id' && !session) session=args[++i];
  else if (args[i] === '--chosen-action') { if (!['update','repair','add-app'].includes(args[++i])) throw new Error(); }
  else if (args[i] !== '--claude-local') throw new Error();
 }
 app ||= env.CLAUDECODE || env.CLAUDE_CODE_SESSION_ID || env.CLAUDE_SESSION_ID ? 'claude-code' : 'codex';
 if (!['claude-code','codex'].includes(app)) throw new Error();
 session ||= app === 'claude-code' ? env.CLAUDE_CODE_SESSION_ID || env.CLAUDE_SESSION_ID : env.CODEX_THREAD_ID;
 if (!session || !/^[A-Za-z0-9_-]+$/.test(session)) throw new Error();
 let messages;
 if (app === 'claude-code') {
  const config = env.CLAUDE_CONFIG_DIR || path.join(env.HOME,'.claude');
  if (!path.isAbsolute(config)) throw new Error();
  const found = directories(path.join(config,'projects')).map(d => path.join(d,session+'.jsonl')).filter(f => fs.existsSync(f));
  if (found.length !== 1) throw new Error();
  const data = rows(found[0]);
  if (!data.some(r => r.sessionId === session && r.message)) throw new Error();
  // A meta row is the app's own note, such as a skill's text, never the person's words.
  messages = data.filter(r => r.sessionId === session && r.type === 'user' && r.message?.role === 'user' && r.isMeta !== true).map(r => r.message);
 } else {
  const config = env.CODEX_HOME || path.join(env.HOME,'.codex');
  if (!path.isAbsolute(config)) throw new Error();
  const all = sessionFiles(path.join(config,'sessions'));
  let found = all.filter(f => path.basename(f).startsWith('rollout-') && path.basename(f).endsWith('-'+session+'.jsonl'));
  if (!found.length) found = all.filter(f => { try { const m=metadata(f); return m.type === 'session_meta' && m.payload?.id === session; } catch { return false; } });
  if (found.length !== 1) throw new Error();
  const data = rows(found[0]);
  const metas = data.filter(r => r.type === 'session_meta');
  if (metas.length !== 1 || data[0] !== metas[0] || metas[0].payload?.id !== session) throw new Error();
  // Forks may carry the parent's messages under the child's metadata. Without a per-message
  // thread identity they cannot safely supply a code. Ask for a fresh chat instead of borrowing one.
  if (metas[0].payload.forked_from_id || metas[0].payload.forkedFromId) throw new Error();
  // The app's own notes in the user role (its environment, its instructions) are never the person's words.
  messages = data.filter(r => r.type === 'response_item' && r.payload?.type === 'message' && r.payload.role === 'user' && !/^\s*(?:<environment_context>|<user_instructions>|# AGENTS\.md instructions)/.test(contentText(r.payload.content))).map(r => r.payload);
 }
 // One rule, with no guessing. Any message from the person that holds anything shaped like a code,
 // wherever it sits in the message, is a code attempt, and the newest attempt decides. If it holds
 // exactly one valid code and nothing else shaped like a code, that code is used; otherwise setup stops
 // and asks for the code on its own, and never uses an earlier code. An /install-bwm request, or a typed
 // $install-bwm, with nothing shaped like a code is a fresh request, so setup asks for the code anew.
 // A skill picked from the $ list is kept as a link the app wrote, [$name](path to the skill's SKILL.md,
 // with / or \), and the app may add the skill's own text as a message of its own: <skill>, its <name>
 // and <path>, its text, then </skill>. Neither is the person's words, so no code is looked for inside
 // the link or in that message, though the person's words around the link still count. A message that
 // starts with the link the app wrote for install-bwm is the same fresh request as /install-bwm.
 // Shaped like a code: up to 64 letters, digits, underscores or hyphens, a dot, and 16 or more more,
 // not joined to letters, digits or dots before it. A code is 3 to 32 letters, digits or hyphens, a
 // dot, and exactly 86 letters, digits, underscores or hyphens.
 const shaped = /(^|[^A-Za-z0-9_.-])([A-Za-z0-9_-]{1,64}\.[A-Za-z0-9_-]{16,})/g;
 const valid = /^[A-Za-z0-9-]{3,32}\.[A-Za-z0-9_-]{86}$/;
 const invocation = /(?:^[\/$](?:[A-Za-z0-9_-]+:)?install-bwm(?:\s|$)|^\[\$?(?:[A-Za-z0-9_-]+:)?install-bwm\]\([^\n]*[\\\/]install-bwm[\\\/]SKILL\.md\)(?:\s|$)|<command-name>\/(?:[A-Za-z0-9_-]+:)?install-bwm<\/command-name>)/;
 const picked = /\[\$[^\[\]\n]+\]\([^\n]*?[\\\/]SKILL\.md\)/g;
 const skillNote = /^<skill>\s*<name>[^\n]*<\/name>\s*<path>[^\n]*<\/path>[\s\S]*<\/skill>$/;
 let attempt = null;
 for (const message of messages) {
  const text = contentText(message.content).trim();
  if (skillNote.test(text)) continue;
  const tries = [...text.replace(picked, ' ').matchAll(shaped)].map(m => m[2]);
  if (tries.length) attempt = tries;
  else if (invocation.test(text)) attempt = null;
 }
 if (!attempt) process.exit(2);
 if (attempt.length !== 1 || !valid.test(attempt[0])) process.exit(4);
 process.stdout.write(attempt[0]);
} catch { fail(); }
BWM_CURRENT_CHAT
}
# Only a chosen step may use this Mac's saved code. The public plugin cannot import the installed
# engine, so these addresses match addressFor(memberAccessCodeAudience()). Tests check that match.
# Output is captured by the calling shell. No saved-code bytes enter an argument, file or environment.
saved_code_on_this_mac() {
 saved_bun=$(installed_reader_bun) || return 1
 BUN_RUNTIME_TRANSPILER_CACHE_PATH=0 "$saved_bun" - <<'BWM_SAVED_CODE' 2>/dev/null
const fs = require('node:fs');
const path = require('node:path');
const {spawnSync} = require('node:child_process');
const usable = code => code.length > 0 && code.length <= 4096 && /^[!-~]+$/.test(code);
try {
 const result = spawnSync(path.join('/usr/bin', 'security'), ['find-generic-password', '-a', '7de8bd60bd7d76d78621ab9ffd02f7b69850b5ccd6c5c899093bfd6633037c3b', '-s', 'Mindy Delivery Credential 868fb8fb323aa8709604e0d5ef592be9cca89360610c8817920d4afe7de07685', '-w'], {
  stdio: ['pipe', 'pipe', 'pipe'], timeout: 5000, maxBuffer: 8192, killSignal: 'SIGKILL'
 });
 try {
  if (result.status === 0 && !result.error) {
   const code = result.stdout.toString('utf8').replace(/\r?\n$/, '');
   if (usable(code)) { process.stdout.write(code); process.exit(0); }
  }
 } finally { result.stdout?.fill(0); result.stderr?.fill(0); }
} catch {
 // A failed, denied or timed-out Keychain read falls through to the private file.
}
let fd;
const bytes = Buffer.alloc(4097);
try {
 const folder = path.join(process.env.HOME, '.mindy/access-code');
 // Never follow a link in the folder path, including the member's hidden MINDY folder.
 let part = path.parse(folder).root;
 for (const name of folder.slice(part.length).split(path.sep)) {
  part = path.join(part, name);
  if (fs.lstatSync(part).isSymbolicLink()) throw new Error();
 }
 const owned = info => info.uid === process.getuid() && !(info.mode & 0o077);
 const directory = fs.lstatSync(folder);
 if (!directory.isDirectory() || !owned(directory) || !(directory.mode & 0o500)) throw new Error();
 const file = path.join(folder, 'mindy-access-code');
 const before = fs.lstatSync(file);
 const plain = info => info.isFile() && info.nlink === 1 && owned(info) && (info.mode & 0o400);
 if (!plain(before) || before.size === 0 || before.size > 4096) throw new Error();
 fd = fs.openSync(file, fs.constants.O_RDONLY | fs.constants.O_NOFOLLOW | fs.constants.O_NONBLOCK);
 const opened = fs.fstatSync(fd);
 if (!plain(opened) || opened.dev !== before.dev || opened.ino !== before.ino) throw new Error();
 let length = 0, read;
 while (length < bytes.length && (read = fs.readSync(fd, bytes, length, bytes.length - length, null))) length += read;
 const code = bytes.subarray(0, length).toString('utf8');
 if (!usable(code)) throw new Error();
 process.stdout.write(code);
} catch {
 process.exitCode = 2;
} finally {
 bytes.fill(0);
 if (fd !== undefined) fs.closeSync(fd);
}
BWM_SAVED_CODE
}
# A name the member's session already exported stays exported when it is given a new value, so every
# program setup starts would be handed it. Each name that will hold the code or its signature half is
# unset first, so setup's own value is never exported.
unset code code_signature saved_code_used chat_result
saved_code_used=false
code=
# A shell failure opening a here document precedes the reader's own exit statuses.
stop_for_chat_temporary_file() {
 if temporary_file_error "$1"; then stop_saying "$temporary_file_message" "$1" "$2"; fi
}

read_setup_code() {
 if [ "${1:-}" = --code-from-chat ]; then
  shift
  chat_status=0
  chat_result=$(code_from_current_chat "$@" 2>&1) || chat_status=$?
  if [ "$chat_status" != 0 ]; then stop_for_chat_temporary_file "$chat_result" "$chat_status"; fi
  # The app can be finishing the current JSONL row when the shell starts.
  if [ "$chat_status" = 1 ] || [ "$chat_status" = 2 ]; then
   sleep 0.2
   chat_status=0
   chat_result=$(code_from_current_chat "$@" 2>&1) || chat_status=$?
   if [ "$chat_status" != 0 ]; then stop_for_chat_temporary_file "$chat_result" "$chat_status"; fi
  fi
  case "$chat_status" in
   0) code=$chat_result ;;
   2) if [ "$chosen_action" = update ] || [ "$chosen_action" = repair ] || [ "$chosen_action" = add-app ]; then
       if chat_result=$(saved_code_on_this_mac 2>&1); then code=$chat_result
       else stop_for_chat_temporary_file "$chat_result" "$?"; fi
       if [ -n "$code" ]; then saved_code_used=true
       else printf '%s\n' "$chosen_no_code_message"; exit 0; fi
      else printf '%s\n' "$no_code_message"; exit 0; fi ;;
   3) printf '%s\n' "$chat_reader_missing_message" | for_the_app; exit 0 ;;
   # The newest code given is not a code: nothing is sent, and no earlier code is used in its place.
   4) if [ -n "$chosen_action" ]; then printf '%s\n' "$chosen_not_a_code_message"; else printf '%s\n' "Sorry, setup couldn’t use that code. Please copy the full MINDy access code from the message it came in, then $start_mindy with it."; fi; exit 0 ;;
   *) printf '%s\n' "$chat_unreadable_message" | for_the_app; exit 0 ;;
  esac
 elif [ "${1:-}" = --code-on-stdin ]; then
  # Internal callers and offline installer rehearsals only. The skill never sends a code this way.
  # The code is read by the system's own sed and tr, never by a program found on PATH.
  code=$(/usr/bin/sed -n '1p' | /usr/bin/tr -d ' \t\r') || code=
 fi
 unset chat_result
 if [ -z "$code" ]; then printf '%s\n' "$no_code_message"; exit 0; fi
 # Keep every existing typed-code sentence. Saved-code stops identify the saved code and retry without it.
 if [ "$saved_code_used" = true ]; then
  not_issued_message="Sorry, the saved access code couldn’t install Build With MINDy. Nothing was installed. If you have a newer Build With MINDy code, please $start_mindy with it. Otherwise, message the BWM group for help."
  not_active_message="Sorry, the saved access code is no longer active, so setup couldn’t install Build With MINDy. $details_received If you have a newer code, please $start_mindy with it. Otherwise, message the BWM group for help."
  unsigned_message="Sorry, setup stopped before installing anything because it couldn’t verify the signature on this MINDy release. $details_received Please check that you’re on your usual internet connection, then $start_mindy and choose the same step again."
  too_many_message="Sorry, MINDy’s setup server is pausing requests from this connection after too many attempts in one minute. Please wait a minute, then $start_mindy and choose the same step again."
  unreachable_message="Sorry, setup couldn’t reach MINDy’s setup server, so we couldn’t receive the details. Please check that you’re online, then $start_mindy and choose the same step again."
  unsigned_unsent_message="Sorry, setup stopped before installing anything because it couldn’t verify the signature on this MINDy release. We couldn’t receive the details. Please check that you’re on your usual internet connection, then $start_mindy and choose the same step again."
  not_active_reports_off_message="Sorry, the saved access code is no longer active, so setup couldn’t install Build With MINDy. $details_reports_off If you have a newer code, please $start_mindy with it. Otherwise, message the BWM group for help."
  unsigned_reports_off_message="Sorry, setup stopped before installing anything because it couldn’t verify the signature on this MINDy release. $details_reports_off Please check that you’re on your usual internet connection, then $start_mindy and choose the same step again."
  details_sent_ending=$same_step_sent_ending
  details_not_taken_ending=$same_step_not_taken_ending
  interrupted_message="Sorry, setup was interrupted. $start_mindy_capital and choose the same step again, please."
 fi
}

exec 2>/dev/null

# The code is a secret. Everything this script prints or keeps goes through redact, which replaces
# the whole code, and its signature half on its own, with [code removed]. Either one shorter than 16
# characters is left alone: a real code is far longer, and its signature half alone is 86 characters,
# so a mistyped scrap, or an ordinary word typed as the code, cannot garble the sentences. A code is
# found even when something that shows nothing has been put inside it (a zero-width space or joiner, a
# soft hyphen, a direction mark, a byte order mark and the like), when it was hard-wrapped across
# lines, with the line break (a Windows one too), and any spaces beside it, inside the code, or when
# the code as typed holds such marks itself. Those are the only things redact looks for: unlike the
# Mac-side utility that sends a mindysetup stop, it has no rule for something merely shaped like a code,
# for a bare run of signature characters, or for a Bearer token.
code_signature=

# The marks that show nothing, as the bytes of their UTF-8, one pattern of alternatives, the same
# marks as mysetup-stop-report.ts: U+00AD, U+034F, U+061C, U+115F and U+1160, U+17B4 and U+17B5,
# U+180B to U+180F, U+200B to U+200F, U+202A to U+202E, U+2060 to U+206F, U+2800, U+3164, U+FE00 to
# U+FE0F, U+FEFF, U+FFA0, U+FFF9 to U+FFFB, U+1D173 to U+1D17A and the tag characters U+E0000 to U+E007F.
invisible_marks=$(printf '\302\255|\315\217|\330\234|\341\205[\237\240]|\341\236[\264\265]|\341\240[\213-\217]|\342\200[\213-\217]|\342\200[\252-\256]|\342\201[\240-\257]|\342\240\200|\343\205\244|\357\270[\200-\217]|\357\273\277|\357\276\240|\357\277[\271-\273]|\360\235\205[\263-\272]|\363\240\200[\200-\277]|\363\240\201[\200-\277]')
# Standard input with the code taken out, a few lines at a time: a code can only be spread over a few
# lines, so each hundred lines are searched together with the last lines of the hundred before, which
# are held back until then. The held-back lines are enough to hold more than the whole code, so a code
# is never cut between two searches, and the cost grows with the length of the input, not with its
# square. When no code long enough is given, the input passes through as it is. The code is in awk's
# environment, so it is the system's own /usr/bin/awk, never an awk found on PATH.
redact() {
	MINDY_SETUP_REDACT_CODE=$code MINDY_SETUP_REDACT_SIGNATURE=$code_signature MINDY_SETUP_INVISIBLE=$invisible_marks LC_ALL=C /usr/bin/awk '
		# A character as plain text inside a pattern.
		function plain(c) { return index("\\^$.[]|()*+?{}", c) ? "\\" c : c }
		# A pattern for the secret with, between each two of its characters, anything that may have been
		# put there: a mark that shows nothing, or a line break with the spaces beside it.
		function wrapped(secret,    re, i, n) {
			re = ""; n = length(secret)
			for (i = 1; i <= n; i++) re = re plain(substr(secret, i, 1)) (i < n ? gap : "")
			return re
		}
		# The held lines with the code taken out. Unless this is the end, all but the last lines are
		# printed, and the last lines stay held: at least `quota` characters that are not spaces, so
		# that a code which starts before them and goes on in the lines still to come is still whole
		# in what is held, and at most 400 lines.
		function flush(final,    k, out, n, lines, start, count, piece, i) {
			for (k = 1; k <= 2; k++) {
				if (pattern[k] == "") continue
				out = ""
				while (match(text, pattern[k]) > 0) { out = out substr(text, 1, RSTART - 1) "[code removed]"; text = substr(text, RSTART + RLENGTH) }
				text = out text
			}
			if (final) { print text; held = 0; return }
			if (text == "") { n = 1; lines[1] = "" } else n = split(text, lines, "\n")
			start = n + 1; count = 0
			while (start > 1 && n - start < 400 && count < quota) {
				start--; piece = lines[start]; gsub(/[ \t\r]/, "", piece); count += length(piece)
			}
			text = ""
			for (i = 1; i < start; i++) print lines[i]
			for (i = start; i <= n; i++) text = text (i > start ? "\n" : "") lines[i]
			held = n - start + 1; fresh = 0
		}
		BEGIN {
			secrets[1] = ENVIRON["MINDY_SETUP_REDACT_CODE"]; secrets[2] = ENVIRON["MINDY_SETUP_REDACT_SIGNATURE"]
			gap = "(" ENVIRON["MINDY_SETUP_INVISIBLE"] "|[ \t\r]*\n[ \t\r]*)*"
			longest = 0
			for (k = 1; k <= 2; k++) {
				# A code typed with such a mark inside it is looked for without it, as the text it is in is.
				gsub(ENVIRON["MINDY_SETUP_INVISIBLE"], "", secrets[k])
				if (length(secrets[k]) >= 16) { pattern[k] = wrapped(secrets[k]); active = 1; if (length(secrets[k]) > longest) longest = length(secrets[k]) }
			}
			quota = 4 * longest + 64
		}
		!active { print; next }
		{ text = (held ? text "\n" : "") $0; held++; if (++fresh >= 100) flush(0) }
		END { if (active && held) flush(1) }'
}
say() { printf '%s\n' "$1" | redact | for_the_app; }
# curl to MINDY's download server, with the code's Authorization header read from a here-document on
# descriptor 3 rather than given as an argument, so the process list never shows the code. It is the
# system's own /usr/bin/curl, by its full path, never a curl found on PATH, and nothing can name
# another one.
# gate_curl <curl arguments>
gate_curl() {
	/usr/bin/curl -H @/dev/fd/3 "$@" 3<<GATE_AUTHORIZATION
Authorization: Bearer $code
GATE_AUTHORIZATION
}
# The first line of a reason worth reading: not blank, not a numbered source excerpt, not a caret,
# not a banner of repeated = - * # ~ or _. A Bun crash report opens with a banner and a block about
# the machine, so its panic line, when there is one, is the reason.
first_meaningful() {
	redact | awk '
		{ gsub(/[[:cntrl:]]/, " ") }
		/^[[:space:]]*$/ { next }
		/^[[:space:]]*[0-9]+[[:space:]]*\|/ { next }
		/^[[:space:]]*\^[[:space:]]*$/ { next }
		/^[[:space:]]*[=*#~_-][=*#~_-][=*#~_-]+[[:space:]]*$/ { next }
		{ line = $0; sub(/^[[:space:]]+/, "", line); sub(/[[:space:]]+$/, "", line) }
		line ~ /^panic[(:]/ { print line; found = 1; exit }
		first == "" { first = line }
		END { if (!found && first != "") print first }'
}
reason_of() {
	for reason_file in "$@"; do
		if [ -f "$reason_file" ]; then
			reason_line=$(first_meaningful <"$reason_file")
			if [ -n "$reason_line" ]; then printf '%s\n' "$reason_line"; return 0; fi
		fi
	done
	return 0
}
# Notes who said a stop's reason and the whole line so full_disk_said can read both ends.
# said_by <tool|engine> <file the reason is read from>
said_by() {
	reason_said_by=$1
	reason_said=$(first_meaningful <"$2" 2>/dev/null) || reason_said=
	reason_diagnostic=
	if [ "$1" = engine ]; then reason_diagnostic=$(sed -n '/^{"diagnostic":"/{p;q;}' "$2" 2>/dev/null) || reason_diagnostic=; fi
}

plugin_root="$(dirname "$0")/.."
tmp=
home=
version_dir=
created_version_dir=false
archive=
finished=false
said=false
told=false
kept=false
signal=
step='starting setup'
stop_message=
install_engine_finished=false
filesystem_stop=false
# Why the engine stopped at our Codex hooks: FILE_UNREADABLE or FILE_NOT_WRITTEN with the person's hooks.json, or NOT_LISTED.
hooks_stop=
hooks_file=
# Which repair step stopped at our Codex hooks: repair (the rest is repaired) or apps (not added to apps yet).
hooks_moment=
# The engine's one word about our Codex hooks. Empty: this version doesn't bring them.
codex_hooks=
short_of_room=
stop_reason=
stop_reason_limit=2000
# Who said the stop's reason, when it is a command's own error rather than setup's own words or a
# server's answer: tool (a command on this computer, such as mkdir or tar) or engine (MINDY's engine,
# or Bun running it), and the whole line it said, never cut short (said_by). Each stop that passes on
# such an error says which, so the no-space line reads the error only where that one puts it
# (full_disk_said).
reason_said_by=
reason_said=
# The engine's second line, with the causes behind its first one (said_by).
reason_diagnostic=
stop_status=
stop_file=
stop_stamp=
report_id=
keep_failure=
send_outcome=
send_exit=
member_names=
version=
active_version=
harness_list=
harnesses_checked=false
# Ready before the first stop, including stops before app discovery.
claude_command=
codex_command=
claude_candidate='not looked up yet'
codex_candidate='not looked up yet'
claude_resolved='not looked up yet'
codex_resolved='not looked up yet'
claude_probes='not looked up yet'
codex_probes='not looked up yet'
cmux_presence=absent
[ "${CMUX_SURFACE_ID+x}" != x ] || cmux_presence=present
# These two send the person to an app by name, so each command in them is written as that app starts it,
# and they are said without the swap for the app the person is in now.
app_stop_message=
app_stop_next=
app_stop_said=false
probe_pid=
watchdog_pid=
probe_seconds=10
# What codex_switch said before the update: empty until it is read, and when it can't be read.
codex_was=
# The gate's own sentences (build-machine-stack src/mindy-gate-rules.js), matched exactly and never
# relayed: the earlier words, and the words the gate uses since it took the decided wording. The
# Old gate replies are compared only. The client shows its own setup sentences.
gate_not_issued_sentence='This code is not one Mike issued. Check the code in Mike'"'"'s message, or ask Mike.'
gate_not_active_sentence='This code is no longer active. Ask Mike.'
gate_too_many_sentence='Too many requests. Wait a minute and try again.'
gate_not_issued_sentence_now="This is not a MINDY access code, so setup can't use it. Copy the code again in full from the message it came in, then type /install-bwm with it."
gate_not_issued_sentence_mindy="This is not a MINDy access code, so setup can't use it. Copy the code again in full from the message it came in, then type /install-bwm with it."
# What the server sends today (its commit 87c878c). The engine never passes these two on: it puts its own words in their place.
gate_not_issued_sentence_live="This is not a MINDY access code, so setup can't use it. Copy the code again in full from the message it came in, then type /mindy with it."
gate_too_many_sentence_live="Too many tries from this internet connection in the last minute, so MINDY's download server is pausing for a moment. Wait a minute, then type /mindy with your access code again."
engine_not_issued_sentence="This is not a MINDy access code, so setup can't use it. Copy the code again in full from the message it came in, then $start_mindy with it."
gate_not_active_sentence_now="This MINDY access code is no longer active, so it can't download MINDY."
gate_not_active_sentence_mindy="This MINDy access code is no longer active, so it can't download MINDy."
gate_too_many_sentence_now="Too many tries from this internet connection in the last minute, so MINDY's download server is pausing for a moment. Wait a minute, then type /install-bwm with your access code again."
gate_too_many_sentence_mindy="Too many tries from this internet connection in the last minute, so MINDy's download server is pausing for a moment. Wait a minute, then type /install-bwm with your access code again."
# The engine's own sentences for a different code already on this Mac: release 1.0.7 and later, and
# release 1.0.6.
engine_different_code_sentence='This Mac already has a different MINDY access code.'
engine_different_code_sentence_mindy='This Mac already has a different MINDy access code.'
engine_different_code_sentence_before='This machine already has a different code. Ask Mike.'

# Whether the text is one of the gate's sentences, in its earlier or its current words.
# is_gate_not_issued <text>, is_gate_not_active <text>, is_gate_too_many <text>
is_gate_not_issued() { [ "$1" = "$gate_not_issued_sentence" ] || [ "$1" = "$gate_not_issued_sentence_now" ] || [ "$1" = "$gate_not_issued_sentence_mindy" ] || [ "$1" = "$gate_not_issued_sentence_live" ]; }
is_gate_not_active() { [ "$1" = "$gate_not_active_sentence" ] || [ "$1" = "$gate_not_active_sentence_now" ] || [ "$1" = "$gate_not_active_sentence_mindy" ]; }
is_gate_too_many() { [ "$1" = "$gate_too_many_sentence" ] || [ "$1" = "$gate_too_many_sentence_now" ] || [ "$1" = "$gate_too_many_sentence_mindy" ] || [ "$1" = "$gate_too_many_sentence_live" ]; }

# Each step names itself before it starts, and its own error output goes to step.err, so an
# unexpected exit under set -eu can say which step stopped and what the failed command said.
begin() {
	step=$1
	if [ -n "$tmp" ]; then
		if step_error=$( { : >"$tmp/step.err"; } 2>&1 ); then
			exec 2>>"$tmp/step.err"
		else
			stop "$step_error" "$?"
		fi
	fi
}

# A name or path as a web address writes it, for the awk programs below: each byte that is not a
# letter, a digit, a slash or one of . _ ~ - as %xx, in lower case, as those programs compare in lower
# case. A file address writes a space as %20, and a letter such as the e in Jose with an accent as %xx
# for each byte of it. Add percent_setup() to BEGIN, then call percent_encode(<text>).
percent_functions='
	function percent_setup(    i) { for (i = 1; i < 256; i++) percent_ord[sprintf("%c", i)] = i }
	function percent_encode(text,    out, i, c) {
		out = ""
		for (i = 1; i <= length(text); i++) {
			c = substr(text, i, 1)
			out = out (c ~ /[A-Za-z0-9\/._~-]/ ? c : sprintf("%%%02x", percent_ord[c]))
		}
		return out
	}'

# The member's own home folder path, set aside as plain text in any letter case, as a Mac's folders
# ignore case, and only as a whole path part: where a slash, a space, a quote, punctuation that closes
# a path, or the end of the line follows it. A longer folder name that begins with it is left as it is.
# The path is also found as a file address writes it, with %20 for each space and %xx for other
# characters.
# set_home_aside <what stands in its place>
set_home_aside() {
	MINDY_SETUP_HOME=$home MINDY_SETUP_HOME_AS=$1 LC_ALL=C awk "$percent_functions"'
		BEGIN {
			percent_setup()
			home = tolower(ENVIRON["MINDY_SETUP_HOME"]); as = ENVIRON["MINDY_SETUP_HOME_AS"]; sub(/\/+$/, "", home)
			if (home != "") {
				spelled[++spellings] = home
				for (i = 1; i <= 2; i++) {
					other = i == 1 ? home : percent_encode(home)
					if (i == 1) gsub(/ /, "%20", other)
					for (j = 1; j <= spellings && other != spelled[j]; j++);
					if (j > spellings) spelled[++spellings] = other
				}
			}
		}
		{
			line = $0
			for (k = 1; k <= spellings; k++) {
				home = spelled[k]; out = ""
				while ((at = index(tolower(line), home)) > 0) {
					after = substr(line, at + length(home), 1)
					if (after == "" || after == "\047" || after ~ /[]\/[:space:]":;,)>`}]/) { out = out substr(line, 1, at - 1) as; line = substr(line, at + length(home)) }
					else { out = out substr(line, 1, at); line = substr(line, at + 1) }
				}
				line = out line
			}
			print line
		}'
}

# The member's names on this Mac, each replaced with [name removed] wherever it stands as a whole
# word, in any letter case: their full name, each word of it of three letters or more, and their user
# name. The longest is removed first, so a user name that is also the first word of the full name
# never leaves the rest of the full name behind. A full name or user name shorter than two characters
# is left alone, as it could not be told from an ordinary letter.
without_names() {
	MINDY_SETUP_NAMES=$member_names LC_ALL=C awk "$percent_functions"'
		function add(name, k) {
			for (k = 1; k <= count; k++) if (names[k] == name) return
			names[++count] = name
		}
		BEGIN {
			percent_setup()
			split(ENVIRON["MINDY_SETUP_NAMES"], list, "\n")
			user = tolower(list[1]); full = tolower(list[2])
			if (length(full) >= 2) add(full)
			words = split(full, part, /[[:space:]]+/)
			for (i = 1; i <= words; i++) if (length(part[i]) >= 3) add(part[i])
			if (length(user) >= 2) add(user)
			# Each name as a file address writes it as well: %20 for a space, and %xx for other characters.
			found = count
			for (i = 1; i <= found; i++) {
				other = names[i]; gsub(/ /, "%20", other); add(other)
				add(percent_encode(names[i]))
			}
			for (i = 2; i <= count; i++) {
				name = names[i]
				for (j = i - 1; j >= 1 && length(names[j]) < length(name); j--) names[j + 1] = names[j]
				names[j + 1] = name
			}
		}
		{
			line = $0
			for (k = 1; k <= count; k++) {
				name = names[k]; size = length(name); out = ""
				while ((at = index(tolower(line), name)) > 0) {
					before = at > 1 ? substr(line, at - 1, 1) : substr(out, length(out), 1)
					after = substr(line, at + size, 1)
					if (before !~ /[A-Za-z0-9_]/ && after !~ /[A-Za-z0-9_]/) { out = out substr(line, 1, at - 1) "[name removed]"; line = substr(line, at + size) }
					else { out = out substr(line, 1, at); line = substr(line, at + 1) }
				}
				line = out line
			}
			print line
		}'
}

# Text from standard input with the marks that show nothing taken out (invisible_marks above), so they
# cannot hide a name, a path or a code in what leaves this Mac.
without_invisible() {
	MINDY_SETUP_INVISIBLE=$invisible_marks LC_ALL=C /usr/bin/awk '{ gsub(ENVIRON["MINDY_SETUP_INVISIBLE"], ""); print }'
}

# Text from standard input as it is kept before anything is looked for in it: a Windows line end is
# one newline and a lone carriage return is a newline, any broken UTF-8 (a byte that is not text, or
# a mark cut off at its end) is dropped, and control characters other than tab and newline are
# dropped. All of that happens before redact, never after it, because taking a stray byte out of the
# middle of a code afterwards would join the code back together once redact had passed over it.
# The text can still hold the code here, so each command is the system's own, never one found on PATH,
# as in without_invisible and redact.
# plain_text
plain_text() {
	LC_ALL=C /usr/bin/sed -e "s/$(printf '\r')\$//" | LC_ALL=C /usr/bin/tr '\r' '\n' \
		| if [ -x /usr/bin/iconv ]; then /usr/bin/iconv -c -f UTF-8 -t UTF-8 2>/dev/null; else /bin/cat; fi \
		| LC_ALL=C /usr/bin/tr -d '\000-\010\013-\037\177'
}

# Text that is about to leave this Mac: made plain text, the marks that show nothing dropped, the code
# and its signature half removed, the member's home folder path replaced with ~, and their names
# removed.
for_sending() {
	plain_text | without_invisible | redact | without_hooks_file | set_home_aside '~' | without_names
}

# The engine names the person's hooks.json for setup's own words. Its path doesn't leave this Mac, and nor does the rest
# of it that the engine's other lines can keep after an apostrophe in a folder's name.
without_hooks_file() {
	LC_ALL=C /usr/bin/sed -E -e '/MINDY_CODEX_HOOKS_FILE_/s/"hooksFile":"([^"\\]|\\.)*"/"hooksFile":"[path]"/' \
		-e "/The hooks file of the ChatGPT app and Codex can't be /s/('outside-MINDY'|\\[path\\])([^\"\\\\]|\\\\.)*/\\1/g"
}

# The private note counts characters. The report counts bytes. Keep UTF-8 characters whole in both.
middle_cut_awk='
	function after_chars(line, count,    offset) {
		offset = 1
		while (count-- > 0) {
			offset++
			while (substr(line, offset, 1) ~ /[\200-\277]/) offset++
		}
		return offset
	}
	function middle_cut(line, limit, characters,    size, tail, left, right, starts) {
		size = length(line)
		if (limit <= 0 || size <= limit) return line
		tail = int((limit - 3) / 2)
		left = limit - 3 - tail
		right = size - tail + 1
		if (characters) {
			starts = line
			gsub(/[\200-\277]/, "", starts)
			if (length(starts) <= limit) return line
			left = after_chars(line, left) - 1
			right = after_chars(line, length(starts) - tail)
		} else {
			while (substr(line, left + 1, 1) ~ /[\200-\277]/) left--
			while (substr(line, right, 1) ~ /[\200-\277]/) right++
		}
		return substr(line, 1, left) "..." substr(line, right)
	}'

# At each note boundary, shorten only the Reason header, leaving the separately capped evidence alone.
shorten_note_reason() {
	LC_ALL=C /usr/bin/awk -v limit="$stop_reason_limit" -v characters="$1" "$middle_cut_awk"'
		!reason_seen && /^Reason: / {
			$0 = "Reason: " middle_cut(substr($0, 9), limit, characters)
			reason_seen = 1
		}
		{ print }'
}

# What for_sending gave, as the inside of a JSON string, at most <bytes> bytes before it is escaped:
# any broken UTF-8 at the cut dropped, then \ " tab and newline escaped. Each field's bytes are capped
# so that the whole report stays inside the download server's 131072 bytes even if every byte had to
# be escaped.
# json_escaped <bytes>
json_escaped() {
	head -c "$1" | if command -v iconv >/dev/null 2>&1; then iconv -c -f UTF-8 -t UTF-8 2>/dev/null; else cat; fi \
		| LC_ALL=C sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e "s/$(printf '\t')/\\\\t/g" \
		| LC_ALL=C awk '{ printf "%s%s", (NR > 1 ? "\\n" : ""), $0 }'
}

# Text read from standard input as the inside of a JSON string: what must not leave this Mac taken
# out first (for_sending), then cut and escaped (json_escaped).
# json_text <bytes> [stop note]
json_text() {
	for_sending | {
		if [ "${2:-}" = 'stop note' ]; then shorten_note_reason 0; else cat; fi
	} | json_escaped "$1"
}

# One line of text as the inside of a JSON string, its line breaks made spaces. What must not leave
# this Mac is taken out before the line breaks become spaces, so a code wrapped across lines is still
# found. When a shorter line is needed, cut its middle after that cleanup so a long home path can be
# removed whole and the end of the reason survives.
# json_line <text> <bytes> [line limit before escaping]
json_line() {
	printf '%s' "$1" | for_sending | LC_ALL=C /usr/bin/awk -v most="${3:-0}" "$middle_cut_awk"'
		{ line = line (NR > 1 ? " " : "") $0 }
		END { printf "%s", middle_cut(line, most, 0) }' | json_escaped "$2"
}

# Restore the full Reason line for for_sending. The local cut can fall inside a private path.
stop_note_with_full_reason() {
	while IFS= read -r note_line; do
		case "$note_line" in
			'Reason: '*) printf 'Reason: %s\n' "$stop_reason"; break ;;
			*) printf '%s\n' "$note_line" ;;
		esac
	done
	cat
}

# Which app is running setup, by the same marks as start_mindy at the top: Claude Code, or Codex, which
# for a member is Codex in the ChatGPT app. The download server reads "Codex" for both.
app_name() {
	if [ -n "${CLAUDECODE:-}" ]; then printf '%s\n' 'Claude Code'
	elif [ -n "${CODEX_INTERNAL_ORIGINATOR_OVERRIDE:-}${CODEX_CLI_PATH:-}${CODEX_THREAD_ID:-}${CODEX_SANDBOX:-}${CODEX_SANDBOX_NETWORK_DISABLED:-}" ]; then printf '%s\n' 'Codex'
	else printf '%s\n' 'not known'; fi
}

# The time a stop happened, once per stop, and the report id made from it: the stop note's file stamp
# and this run's process id, the same for every send of this stop and new for the next stop.
stop_time() {
	[ -z "$stop_stamp" ] || return 0
	stop_stamp=$(date -u +%Y-%m-%dT%H:%M:%SZ) || stop_stamp=unknown-time
	report_id="$(printf '%s\n' "$stop_stamp" | tr ':' '-')-$$"
}

# Sends the stop's details to MINDY's download server, as build-machine-stack's
# src/mindy-setup-stop-rules.js reads them (report mindy-setup-stop/v1), with the whole code as the
# proof the sender holds it, exactly as the release list is asked for. Only the code's membership
# number, the part before the dot, is in the report itself. The member's home folder path, their
# names and the code never leave this Mac in the report: step, reason and stop note go through
# for_sending first. Call it only as a condition (if send_stop_report), so that set -e leaves its
# failures to it. It returns:
#   0 the server took the report: a 2xx answer whose body says "received": true, as the gate's
#     answer for a new stop (201) and for one it already had (200) both do (build-machine-stack
#     src/api/mindy-setup-stops.js)
#   1 something answered without taking it: any other status, or a 2xx without that body, such as a
#     filtering proxy or a Wi-Fi sign-in page answering in the server's place
#   2 the server was not reached: curl stopped, or there was no answer (status 000)
#   3 the code is not a MINDY access code: it has no membership number to send, or the route answered
#     403, which it gives only for a code it never issued, whatever the words of its refusal
# Whatever it returns, send_outcome says what came of it, for the note.
mindy_reports_match() (
 [ -n "$1" ] || return 1
 dir="$1/.mindy"
 file="$dir/reports.json"
 [ ! -L "$dir" ] && [ -d "$dir" ] && [ -r "$dir" ] && [ -x "$dir" ] || return 1
 [ ! -L "$file" ] && [ -f "$file" ] && [ -r "$file" ] || return 1
 uid=$(/usr/bin/id -u) || return 1
 info=$(/usr/bin/stat -f '%l %u %Op %z' "$file") || return 1
 case "$info" in "1 $uid "*00" "*) ;; *) return 1 ;; esac
 [ "${info##* }" -le 4096 ] || return 1
 # Flatten JSON whitespace, keeping token boundaries. A NUL dropped by the
 # shell or a short read must never turn a damaged setting into permission.
 value=$(LC_ALL=C /usr/bin/tr '\t\r\n' '   ' 2>/dev/null <"$file") || return 1
 [ "$(printf '%s' "$value" | /usr/bin/wc -c)" -eq "${info##* }" ] || return 1
 printf '%s\n' "$value" | /usr/bin/grep -Eq '^ *\{ *"off" *: *(true|false) *\} *$' || return 1
 [ "$(printf '%s' "$value" | /usr/bin/tr -d ' ')" = "$2" ]
)
mindy_reports_off() (
 h=${1:-${home:-}}
 dir="$h/.mindy"
 file="$dir/reports.json"
 if [ -d "$h" ] && [ -r "$h" ] && [ -x "$h" ] && [ ! -L "$dir" ]; then
  [ -e "$dir" ] || return 1
  if [ -d "$dir" ] && [ -r "$dir" ] && [ -x "$dir" ] && [ ! -L "$file" ] && [ ! -e "$file" ]; then return 1; fi
 fi
 if mindy_reports_match "$h" '{"off":false}'; then return 1; fi
 return 0
)
mindy_reports_set_off() {
 mindy_reports_match "${1:-${home:-}}" '{"off":true}'
}
send_stop_report() {
	if mindy_reports_off "$home"; then send_outcome='no, reports are off'; return 4; fi
	send_exit=
	membership_number=${code%.*}
	case "$membership_number" in
		''|*[!A-Za-z0-9-]*) send_outcome='no, the access code has no membership number'; return 3 ;;
	esac
	if [ "$membership_number" = "$code" ] || [ "${#membership_number}" -lt 3 ] || [ "${#membership_number}" -gt 32 ]; then
		send_outcome='no, the access code has no membership number'
		return 3
	fi
	member_names=$(printf '%s\n%s\n' "$(id -un 2>/dev/null || :)" "$(id -F 2>/dev/null || :)")
	stop_time
	report_step=$(json_line "$step" 200)
	report_reason=$(json_line "$stop_reason" "$stop_reason_limit" "$stop_reason_limit")
	report_note=
	# The note, or, when it could not be kept, why not, as the member is not told.
	if [ "$note_kept" = true ] && [ -f "$stop_file" ]; then
		report_note=$(stop_note_with_full_reason <"$stop_file" | json_text 60000 'stop note')
	elif [ -n "$keep_failure" ]; then
		# Remove the home path before applying the 300-byte budget to the failed-note reason.
		note_prefix='The stop note could not be kept on this Mac: '
		report_note=$(json_line "$note_prefix$keep_failure" 2000 "$((${#note_prefix} + 300))")
	fi
	report_app=$(app_name)
	report_mindy_version=$(json_line "$version" 64)
	report_macos_version=$(json_line "$(sw_vers -productVersion 2>/dev/null || :)" 64)
	send_answer=$(printf '{"report":"mindy-setup-stop/v1","reportId":"%s","membershipNumber":"%s","step":"%s","reason":"%s","stopNote":"%s","app":"%s","mindyVersion":"%s","macosVersion":"%s","stoppedAt":"%s"}' \
		"$report_id" "$membership_number" "$report_step" "$report_reason" "$report_note" "$report_app" "$report_mindy_version" "$report_macos_version" "$stop_stamp" \
		| gate_curl -sS --connect-timeout 5 --max-time 10 -H 'Content-Type: application/json' --data-binary @- -w '\n%{http_code}' 'https://gate.mindy.build/mindy/setup-stops' 2>/dev/null)
	send_exit=$?
	if [ "$send_exit" != 0 ]; then send_outcome="no, curl stopped with exit status $send_exit"; return 2; fi
	# The answer's body, then its status on the last line.
	send_status=$(printf '%s\n' "$send_answer" | tail -n 1)
	case "$send_status" in
		2[0-9][0-9])
			if [ "$(printf '%s\n' "$send_answer" | sed '$d' | /usr/bin/plutil -extract received raw -expect bool -o - -- - 2>/dev/null)" = true ]; then
				send_outcome="yes, the answer was status $send_status"
				return 0
			fi
			send_outcome="no, the answer was status $send_status but did not say the stop was received"
			return 1 ;;
		000|'') send_outcome='no, there was no answer'; return 2 ;;
		403) send_outcome='no, the answer was status 403, as the code was not issued'; return 3 ;;
	esac
	send_outcome="no, the answer was status $send_status"
	return 1
}

# Whether one line of a command's own error says the disk is full, read only in the place where that
# command puts its error, never where a path or a file name can be (each form below was read from the
# real commands on a full disk on 14 October 2026):
# - tool, a command on this computer: "<command>: <path>: <error>", the system's words for the error
#   last, after any path, as mkdir, mktemp, tar and the shell say it ("mkdir: <path>: No space left on
#   device", "package/x: Write failed: No space left on device"). Only a line that ends with exactly
#   ": No space left on device" is a full disk.
# - engine, MINDY's engine: its stop line is JSON. Its "code" is the system's own code for the error,
#   "ENOSPC", when a write on this computer failed; when MINDY could not be set up, its message starts
#   with the system's code and words; when the code could not be saved, its detail has the system's
#   code and words straight after the engine's own fixed words for what could not be written or
#   replaced: the verifier record, when it is first written and when an app is added to it; and the
#   private file, when the Keychain did not take the code, where the engine's fixed words name the
#   file or folder in the member's own home folder that could not be written or made. Bun, when
#   the engine stops without that line, starts with the system's code and words and puts any path last
#   ("ENOSPC: no space left on device, open '<path>'"). The engine's second line, its diagnostic, has
#   "[path]" where a path was, but part of a name with a quote mark or a colon can stay after it. So
#   the system's code and words are read there only before the first "[path]".
# Words anywhere else, such as inside a path or a file name, or the bare code ENOSPC, are never read.
# full_disk_said <tool|engine> <line>
full_disk_said() {
	case "$1" in
		tool) case "$2" in *': No space left on device') return 0 ;; esac ;;
		engine)
			case "$2" in
				'ENOSPC: no space left on device, '*|'{"code":"ENOSPC",'*|'{"code":"MINDY_HOME_RUNTIME_LAY_FAILED","message":"ENOSPC: no space left on device, '*) return 0 ;;
				'{"diagnostic":"'*) case "${2%%'[path]'*}" in *'ENOSPC: no space left on device, '*) return 0 ;; esac ;;
				'{"case":"setup-record-not-written","code":"CREDENTIAL_PLACEMENT_FAILED","detail":"the verifier record could not be written: ENOSPC: no space left on device, '*) return 0 ;;
				'{"case":"setup-record-not-written","code":"CREDENTIAL_PLACEMENT_FAILED","detail":"the verifier record'"'"'s harnesses could not be replaced: ENOSPC: no space left on device, '*) return 0 ;;
				'{"case":"keychain-out-of-reach-and-file-not-written","code":"CREDENTIAL_PLACEMENT_FAILED","detail":"the Keychain did not take the code ('*)
					# The Keychain's own words come first and can name a keychain, so the engine's words for
					# the private file must be there exactly once: then what follows them is the engine's.
					# Either the system's code and words straight away, or the engine's fixed words for the
					# file or folder that could not be written or made, which are always in this member's
					# home folder, and then straight away the system's code and words.
					private_file_first=${2#*"); the private file could not be written: "}
					private_file_last=${2##*"); the private file could not be written: "}
					if [ "$private_file_first" = "$private_file_last" ]; then
						case "$private_file_last" in 'ENOSPC: no space left on device, '*) return 0 ;; esac
						private_file_home=${home:-}
						private_file_home=${private_file_home%/}
						if [ -n "$private_file_home" ]; then
							case "$private_file_last" in
								"the folder $private_file_home/.mindy could not be made: ENOSPC: no space left on device, "*|\
								"the folder $private_file_home/.mindy/access-code could not be made: ENOSPC: no space left on device, "*|\
								"the file $private_file_home/.mindy/access-code/mindy-access-code could not be written: ENOSPC: no space left on device, "*|\
								"the file $private_file_home/.mindy/access-code/membership-number could not be written: ENOSPC: no space left on device, "*) return 0 ;;
							esac
						fi
					fi ;;
			esac ;;
	esac
	return 1
}

# Whether this computer has no network at all, by its own routing table: route says "not in table"
# when asked for the default route, for IPv4 and for IPv6 alike. The question is fixed and the answer is
# route's own words, so nothing read here can hold a path or a file name. A route that cannot be asked,
# as in a sandbox, or any other answer, does not say this computer is offline.
# The system's own route is asked, /sbin/route, by its full path, never a route found on PATH, and
# nothing can name another one.
offline_here() {
	for route_family in -inet -inet6; do
		case "$(/sbin/route -n get "$route_family" default 2>&1)" in *'not in table'*) ;; *) return 1 ;; esac
	done
	return 0
}

# The one line for a cause the member can fix themselves, or nothing. Only two causes are recognised,
# and only for certain; anything else adds no line and nothing raw is shown. Neither is ever read from
# text that can hold a path or a file name.
# - No space: the stop's reason is a command's own error, and the command said the disk is full, in the
#   place it puts its error (full_disk_said), or the engine said it in its second line; or the stop note could not be kept because the disk is
#   full, as mkdir or the shell said it. A reason in setup's own words or from a server's answer is not
#   a command's error, so it never gives this line.
# - No internet: the details could not reach us either (send_stop_report returned 2), and this computer
#   has no network route at all (offline_here). What any step or tool said is not read for this.
# fixable_line <what send_stop_report returned>
fixable_line() {
	if { [ -n "$reason_said_by" ] && full_disk_said "$reason_said_by" "$reason_said"; } || full_disk_said engine "$reason_diagnostic" || full_disk_said tool "$keep_failure"; then
		printf '%s\n' "$no_space_line"
		return 0
	fi
	if [ "$1" = 2 ] && offline_here; then printf '%s\n' "$no_internet_line"; fi
	return 0
}

# The step and any recognised cause come before the receipt. The fix comes after it.
# stopped_line <what send_stop_report returned> <retry instructions>
stopped_line() {
	fixable=$(fixable_line "$1")
	fix_next=
	case "$step" in
		'finding your home folder') opening="Sorry, setup couldn't find your home folder, so it stopped before installing anything." ;;
		*) opening="Sorry, setup stopped while $step." ;;
	esac
	if [ -n "$short_of_room" ]; then opening='Sorry, setup stopped before updating MINDy.'; fixable=$update_room_line; fi
	case "$fixable" in "$no_space_line"|"$update_room_line") fix_next=$no_space_next ;; esac
	printf '%s\n' "$opening${fixable:+ $fixable} $receipt_line${fix_next:+ $fix_next} $2${help_line:+ $help_line}"
}

# Filesystem refusals need Team MINDY, not another identical install attempt.
# Setup has already downloaded files and enrolled the code before this check, so
# these messages cannot say that nothing on the computer was changed.
# disk_stop_line <what send_stop_report returned>
disk_stop_line() {
	if [ "$1" = 0 ] && [ -n "$active_version" ]; then
		disk_existing_sent_sentence="Sorry, setup stopped because it couldn’t check that Build With MINDy can use this disk. $details_received You can keep using your current Build With MINDy installation. We will message you. Sorry setup has stopped here."
		printf '%s\n' "$disk_existing_sent_sentence"
	elif [ "$1" = 0 ]; then
		disk_fresh_sent_sentence="Sorry, setup stopped because it couldn’t check that Build With MINDy can use this disk. $details_received We will message you. $fresh_setup_help"
		printf '%s\n' "$disk_fresh_sent_sentence"
	elif [ "$1" = 4 ] && [ -n "$active_version" ]; then
		printf '%s\n' "Sorry, setup stopped because it couldn’t check that Build With MINDy can use this disk. You can keep using your current Build With MINDy installation. $details_reports_off Type /bwmteam in a new chat or go to https://install.mindy.build/help and tell us setup stopped at the disk check. Sorry this has left you with more to do."
	elif [ "$1" = 4 ]; then
		disk_fresh_reports_off_sentence="Sorry, setup stopped because it couldn’t check that Build With MINDy can use this disk. $details_reports_off Ask in the BWM group or go to https://install.mindy.build/help and tell us setup stopped at the disk check. Sorry this has left you with more to do."
		printf '%s\n' "$disk_fresh_reports_off_sentence"
	elif [ -n "$active_version" ]; then
		printf '%s\n' "Sorry, setup stopped because it couldn’t check that Build With MINDy can use this disk. You can keep using your current Build With MINDy installation. We couldn’t receive the details. Please check that you’re online, then type /bwmteam in a new chat and tell us setup stopped at the disk check. Sorry this has left you with more to do."
	else
		disk_fresh_unsent_sentence="Sorry, setup stopped because it couldn’t check that Build With MINDy can use this disk. We couldn’t receive the details. Please check that you’re online, then ask in the BWM group and tell us setup stopped at the disk check. Sorry this has left you with more to do."
		printf '%s\n' "$disk_fresh_unsent_sentence"
	fi
}

# The engine's own output can repeat the access code, so only the Mac's own programs read it.
# Reads from the engine's first line why it stopped at our Codex hooks. Only a chosen update has words for NOT_LISTED.
read_hooks_stop() {
	hooks_stop=$(/usr/bin/head -n 1 "$1" | /usr/bin/sed -n 's/^{"code":"MINDY_CODEX_HOOKS_\([A-Z_]*\)",.*/\1/p')
	case "$hooks_stop" in
		FILE_UNREADABLE|FILE_NOT_WRITTEN)
			hooks_file=$(/usr/bin/head -n 1 "$1" | /usr/bin/plutil -extract hooksFile raw -expect string -o - -- -) || hooks_file=
			[ -n "$hooks_file" ] || hooks_stop= ;;
		NOT_LISTED) if [ "$action$chosen_action" != updateupdate ] || [ -n "$hooks_moment" ]; then hooks_stop=; fi ;;
		*) hooks_stop= ;;
	esac
}
# The engine put back what it had begun, and only the person can mend their hooks.json. The same words are in
# mindy-setup-windows.ps1, and for mindy recover in codex-hooks-lay.ts.
hooks_stop_lines() {
	if [ "$hooks_stop" = NOT_LISTED ]; then
		printf '%s\n' "Sorry, the update stopped before it changed anything, and your MINDy still works as it did. MINDy couldn't put its safety check in its new place for the ChatGPT app and Codex. $start_mindy_capital and choose the update again. If it stops here again, open https://install.mindy.build/help"
		return 0
	fi
	hooks_opening='Sorry, setup stopped before it changed anything. The ChatGPT app and Codex keep'
	hooks_choice='again.'
	hooks_cannot=', so MINDy can'\''t add its safety check there'
	if [ "$hooks_moment" = apps ]; then
		hooks_opening="Sorry, MINDy couldn't be added to your apps yet. The ChatGPT app and Codex keep"
		hooks_choice='and choose Repair MINDy again.'
		hooks_cannot=
	elif [ "$hooks_moment" = repair ]; then
		hooks_opening="MINDy is repaired, but its safety check can't work in the ChatGPT app or Codex yet. They keep"
		hooks_choice='and choose Repair MINDy again.'
		hooks_cannot=
	elif [ "$action" = update ] && [ "$chosen_action" = update ]; then
		hooks_opening='Sorry, the update stopped before it changed anything, and your MINDy still works as it did. The ChatGPT app and Codex keep'
		hooks_choice='and choose the update again.'
	fi
	if [ "$hooks_stop" = FILE_UNREADABLE ]; then
		printf '%s\n' "$hooks_opening their hooks in a file called hooks.json, and something in yours can't be read$hooks_cannot. To fix it, start a new chat and paste this:" \
			"Please find what can't be read in $hooks_file, tell me what it is, and mend it without removing any of my hooks."
	else
		printf '%s\n' "$hooks_opening their hooks in a file called hooks.json, and MINDy couldn't add its safety check to yours. Close any program that has $hooks_file open, then $start_mindy $hooks_choice If it stops here again, start a new chat and paste this:" \
			"Please find out why $hooks_file can't be changed, and tell me. Ask me before you put it right, and don't change what's in it."
	fi
	printf '%s\n' "Then $start_mindy $hooks_choice"
}

write_refused() {
	case "$1" in
		*': Operation not permitted'|*': Permission denied'|*': Read-only file system') return 0 ;;
	esac
	return 1
}

# Match the shell's own diagnostics for its here documents and redirects into this run's
# scratch folder. A server response or a tool's output containing similar words is not one.
temporary_file_error() {
	if ! write_refused "$1"; then return 1; fi
	case "$1" in
		"$0":*": cannot create temp file for here document: "*) return 0 ;;
		"$0":*": cannot create temporary file: "*) return 0 ;;
		"$0":*": "*)
			[ -n "$tmp" ] || return 1
			case "$1" in
				"$0":*": $tmp/"*": "*|"$0":*": cannot create $tmp/"*": "*) return 0 ;;
			esac ;;
	esac
	return 1
}

# Keep the private note before sending so the report can carry it. Wait for the receipt before
# printing the stop, then record what the member saw. Raw reasons stay in the note and report.
# Signals and failures that cannot send use their own wording.
# tell <setup exit status>
tell() {
	# The engine can also name the final step in a failure of its own. Preserve its diagnosis.
	if [ -z "$stop_message" ] && { [ "$install_engine_finished" = true ] || [ "$step" != 'setting up MINDy on this computer' ]; }; then
		shell_reason=
		if [ -n "$tmp" ]; then shell_reason=$(reason_of "$tmp/step.err"); fi
		if ! temporary_file_error "$stop_reason" && temporary_file_error "$shell_reason"; then
			stop_reason=$shell_reason
		fi
		if temporary_file_error "$stop_reason"; then
			if [ "$install_engine_finished" = true ]; then stop_message=$late_temporary_file_message
			else stop_message=$temporary_file_message; fi
		fi
	fi
	[ -n "$stop_reason" ] || stop_reason="the command for $step gave no reason${stop_status:+ (exit status $stop_status)}"
	stop_time
	if keep_stop "$1"; then note_kept=true; else note_kept=false; fi
	send_outcome=
	if [ -n "$signal" ]; then
		send_outcome='no, a signal stopped setup'
		said_line=$interrupted_message
	elif [ "$stop_message" = "$temporary_file_message" ] && [ -z "$code" ]; then
		said_line=$stop_message
	elif [ "$stop_message" = "$not_issued_message" ] || [ "$stop_message" = "$too_many_message" ] || [ "$stop_message" = "$unreachable_message" ]; then
		said_line=$stop_message
	else
		if send_stop_report; then sent=0; else sent=$?; fi
		receipt_line=
		case "$sent" in
			0) receipt_line=$details_received ;;
			1|2) receipt_line=$details_unconfirmed ;;
			4) receipt_line=$details_reports_off ;;
		esac
		help_line=
		if [ "$sent" = 4 ]; then
			if [ -z "$active_version$installed_version" ]; then help_line=$reports_off_fresh_help
			else help_line=$reports_off_installed_help; fi
		else
			if [ -z "$active_version$installed_version" ]; then
				help_line=$fresh_setup_help
			fi
			if [ -n "$short_of_room" ]; then help_line=$installed_help; fi
		fi
		case "$sent" in
			0)
				if [ -n "$stop_message" ]; then said_line=$stop_message
				else said_line=$(stopped_line 0 "$details_sent_ending"); fi ;;
			3) said_line=$not_issued_message ;;
			4)
				if [ "$stop_message" = "$not_active_message" ]; then said_line=$not_active_reports_off_message
				elif [ "$stop_message" = "$different_code_message" ]; then said_line=$different_code_reports_off_message
				elif [ "$stop_message" = "$unsigned_message" ]; then said_line=$unsigned_reports_off_message
				else said_line=$(stopped_line 4 "$details_sent_ending"); fi ;;
			*)
				if [ "$stop_message" = "$not_active_message" ]; then said_line=$not_active_unsent_message
				elif [ "$stop_message" = "$different_code_message" ]; then said_line=$different_code_unsent_message
				elif [ "$stop_message" = "$unsigned_message" ]; then said_line=$unsigned_unsent_message
				else said_line=$(stopped_line "$sent" "$details_not_taken_ending"); fi ;;
		esac
		if [ "$filesystem_stop" = true ] && [ "$sent" != 3 ]; then said_line=$(disk_stop_line "$sent"); fi
		if [ "$hooks_stop" = NOT_LISTED ]; then
			# On a line of its own, because these words end with an address.
			said_line="$(hooks_stop_lines)${receipt_line:+
$receipt_line}"
			app_stop_said=true
		elif [ -n "$hooks_stop" ]; then
			# Said as it is: a path must reach the person unchanged, whatever its folders are called.
			said_line="$(hooks_stop_lines)${receipt_line:+ $receipt_line}"
			app_stop_said=true
		elif [ -n "$app_stop_next" ]; then
			said_line="$app_stop_message${receipt_line:+ $receipt_line} $app_stop_next${help_line:+ $help_line}"
			app_stop_said=true
		elif [ -n "$app_stop_message" ]; then said_line=$app_stop_message; app_stop_said=true; fi
		case "$stop_message" in
			"$memory_first_message")
				said_line="Sorry, setup stopped because it couldn’t find MINDy TimeSaver on this Mac.${receipt_line:+ $receipt_line} $memory_first_message${help_line:+ $help_line}" ;;
			"$temporary_file_message")
				said_line="$temporary_file_opening${receipt_line:+ $receipt_line} $temporary_file_retry" ;;
			"$late_temporary_file_message") said_line=$stop_message ;;
			"$unsigned_message")
				if [ "$sent" != 3 ]; then said_line="$said_line${help_line:+ $help_line}"; fi ;;
		esac
	fi
	if [ "$app_stop_said" = true ]; then printf '%s\n' "$said_line" | redact || :
	else say "$said_line" || :; fi
	told=true
	if [ "$note_kept" = true ]; then
		{
			[ -z "$send_outcome" ] || printf 'Sent to MINDy: %s\n' "$send_outcome"
			printf 'Said to the member: %s\n' "$said_line"
		} | redact >>"$stop_file" 2>/dev/null || :
	fi
	# After the stop's own words, so that reading the switch never holds them back.
	if [ "$codex_was" = false ] && [ "$(codex_switch)" = true ]; then
		switch_line='Build With MINDy was switched off in the ChatGPT app and Codex. It is switched on now. If your commands are being stopped, switch it off again: click your account name at the bottom left of the ChatGPT app, then Settings, then Plugins. If it already shows as off there, quit the ChatGPT app completely, open it again and look once more.'
		say "$switch_line" || :
		[ "$note_kept" = false ] || printf 'Said to the member: %s\n' "$switch_line" >>"$stop_file" 2>/dev/null || :
	fi
}

# The download server's own sentence from an error answer, when it gave one.
server_error() {
	sed -n 's/.*"error"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$1" 2>/dev/null | head -n 1
}

# An answer other than 200. The script never shows the download server's own words. Three of the
# gate's answers are matched exactly, in its earlier or its current words, each to the decided message
# for it (the gate's rules are build-machine-stack src/mindy-gate-rules.js; it refuses with 403 and
# limits with 429): the code was not issued, the code is no longer active (its answer for a revoked or
# expired code too), and too many tries. Any other answer, whether from the gate or from something in
# the way such as a proxy, stops with setup's sentence for the step. The stop note and the report keep
# the status and the answer's own message after it, and the note keeps the whole answer.
# stop_for_status <status> <answer file>
stop_for_status() {
	message=$(server_error "$2")
	status_reason="the answer was status $1"
	case "$1" in
		401|403)
			if is_gate_not_issued "$message"; then stop_saying "$not_issued_message" "$status_reason: $message"; fi
			if is_gate_not_active "$message"; then stop_saying "$not_active_message" "$status_reason: $message"; fi ;;
		429)
			if is_gate_too_many "$message"; then stop_saying "$too_many_message" "$status_reason: $message"; fi ;;
	esac
	kept_message=$(printf '%s\n' "$message" | first_meaningful)
	if [ -n "$kept_message" ]; then stop "$status_reason: $kept_message"; fi
	stop "$status_reason"
}

# The enrol and install steps ask the gate for themselves, and pass the gate's two code sentences on
# inside their own answer. Either one stops with the decided message for it, as on the direct route.
# Only the step's reason line is read for them, so a sentence elsewhere in its output, such as an
# earlier answer it repeats, does not stand in for why the step stopped.
# stop_for_gate_sentence <step output> <exit status of the step's command>
stop_for_gate_sentence() {
	gate_reason=$(reason_of "$1")
	for gate_sentence in "$gate_not_issued_sentence" "$gate_not_issued_sentence_now" "$gate_not_issued_sentence_mindy" "$engine_not_issued_sentence"; do
		case "$gate_reason" in *"$gate_sentence"*) stop_saying "$not_issued_message" "$gate_reason" "$2" ;; esac
	done
	for gate_sentence in "$gate_not_active_sentence" "$gate_not_active_sentence_now" "$gate_not_active_sentence_mindy"; do
		case "$gate_reason" in *"$gate_sentence"*) stop_saying "$not_active_message" "$gate_reason" "$2" ;; esac
	done
}

# curl could not reach the download server at all: 5 no proxy, 6 no host, 7 no connection, 28 timed
# out, 35 no TLS connection. Any other curl failure, such as 23 (could not write) or 56 (cut off
# mid-transfer), is an ordinary stop with curl's own line as the reason.
# stop_for_curl <exit status> <error file>
stop_for_curl() {
	case "$1" in 5|6|7|28|35) stop_saying "$unreachable_message" "$(reason_of "$2")" "$1" ;; esac
	stop "$(reason_of "$2")" "$1"
}

plugin_version() {
	plugin_version_value=$(sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$plugin_root/.claude-plugin/plugin.json" 2>/dev/null | head -n 1)
	printf '%s\n' "${plugin_version_value:-unknown}"
}

# Every failed run keeps its evidence at ~/.mindy/setup-stops/<UTC time>.txt, readable only by the
# member, so the reason and evidence can be read afterwards. $tmp is still removed. When the note cannot be
# kept, keep_stop returns 1 and leaves the first line of why in keep_failure.
# keep_stop <setup exit status>
keep_stop() {
	[ "$kept" = false ] || return 0
	kept=true
	keep_failure=
	if [ -z "$home" ]; then keep_failure='HOME is not set'; return 1; fi
	stops="$home/.mindy/setup-stops"
	if keep_error=$( (umask 077 && mkdir -p "$stops") 2>&1 ); then :; else
		keep_failure=$(printf '%s\n' "$keep_error" | first_meaningful)
		[ -n "$keep_failure" ] || keep_failure="$stops could not be made"
		return 1
	fi
	stop_time
	file_stamp=$(printf '%s\n' "$stop_stamp" | tr ':' '-')
	stop_file="$stops/$file_stamp.txt"
	[ ! -e "$stop_file" ] || stop_file="$stops/$file_stamp-$$.txt"
	if [ -n "$stop_status" ]; then step_status_text=$stop_status
	elif [ -n "$signal" ]; then step_status_text="none, $(signal_named) stopped it"
	else step_status_text='none, a check stopped it'; fi
	if keep_error=$( (
		umask 077
		{
			printf '%s\n' 'MINDy setup stop'
			printf 'Time (UTC): %s\n' "$stop_stamp"
			printf 'Report id: %s\n' "$report_id"
			printf 'App: %s\n' "$(app_name)"
			printf 'Step: %s\n' "$step"
			printf 'Reason: %s\n' "$stop_reason"
			printf 'Step exit status: %s\n' "$step_status_text"
			printf 'Setup exit status: %s\n' "$1"
			printf 'MINDy version on the download server: %s\n' "${version:-not known yet}"
			printf 'MINDy version already installed: %s\n' "${active_version:-none}"
			if [ "$harnesses_checked" = true ]; then printf 'Harnesses for this setup: %s\n' "${harness_list:-none found}"; else printf 'Harnesses for this setup: not checked yet\n'; fi
			printf 'CMUX_SURFACE_ID: %s\n' "$cmux_presence"
			printf 'Claude candidate: %s\nClaude resolved file: %s\nClaude probes: %s\n' "$claude_candidate" "$claude_resolved" "$claude_probes"
			printf 'Codex candidate: %s\nCodex resolved file: %s\nCodex probes: %s\n' "$codex_candidate" "$codex_resolved" "$codex_probes"
			printf 'Plugin version: %s\n' "$(plugin_version)"
			printf 'Machine (uname -m): %s\n' "$(uname -m 2>/dev/null || printf 'unknown')"
			printf 'macOS: %s\n' "$(sw_vers -productVersion 2>/dev/null || printf 'unknown')"
			if [ -n "$tmp" ]; then
				evidence_limit=65536
				for evidence in "$tmp"/*.out "$tmp"/*.err "$tmp"/packument.json; do
					[ "$evidence" != "$tmp/app-probe.out" ] && [ "$evidence" != "$tmp/app-probe.err" ] || continue
					[ -s "$evidence" ] || continue
					printf '\n--- %s ---\n' "${evidence##*/}"
					# Redact ends each line with a newline. Count that byte so a line cut by head
					# is dropped before for_sending can see a partial path.
					redact <"$evidence" | head -c "$evidence_limit" \
						| LC_ALL=C /usr/bin/awk -v limit="$evidence_limit" '{ bytes += length($0) + 1; if (bytes <= limit) print }'
					printf '\n'
				done
			fi
		} | redact | shorten_note_reason 1 >"$stop_file"
	) 2>&1 ) && [ -s "$stop_file" ]; then return 0; fi
	keep_failure=$(printf '%s\n' "$keep_error" | first_meaningful)
	[ -n "$keep_failure" ] || keep_failure="$stop_file could not be written"
	rm -f "$stop_file" 2>/dev/null || :
	return 1
}

# Probes and their timers run in separate process groups, including any children they start.
stop_app_probe() {
	[ -z "$probe_pid" ] || kill -KILL -- "-$probe_pid" 2>/dev/null || :
	[ -z "$watchdog_pid" ] || kill -KILL -- "-$watchdog_pid" 2>/dev/null || :
	[ -z "$probe_pid" ] || wait "$probe_pid" 2>/dev/null || :
	[ -z "$watchdog_pid" ] || wait "$watchdog_pid" 2>/dev/null || :
	probe_pid=; watchdog_pid=
}

cleanup() {
	exit_status=$?
	set +e
	trap '' HUP INT TERM
	stop_app_probe
	if [ "$finished" = false ]; then
		if [ "$said" = false ]; then
			said=true
			stop_message=
			if [ -n "$signal" ]; then
				stop_status=
				stop_reason="it was stopped by $(signal_named)"
			else
				stop_status=$exit_status
				# Only the shell and the commands a step runs write to step.err: the engine's and curl's
				# errors go to their own files.
				said_by tool "$tmp/step.err"
				stop_reason=$(reason_of "$tmp/step.err")
				[ -n "$stop_reason" ] || stop_reason="a command stopped with exit status $exit_status"
			fi
			tell "$exit_status"
		elif [ "$told" = false ] && [ -n "$signal" ]; then
			# A signal stopped setup while it was sending a stop's details, before it said anything.
			say "$interrupted_message" || :
			told=true
			[ "${note_kept:-false}" = false ] || printf 'Said to the member: %s\n' "$interrupted_message" | redact >>"$stop_file" 2>/dev/null || :
		fi
		keep_stop "$exit_status" || :
		if [ -n "$archive" ] && [ -f "$archive" ]; then rm -f "$archive"; fi
		if [ "$created_version_dir" = true ] && [ -n "$version_dir" ]; then rm -rf "$version_dir"; fi
	fi
	if [ -n "$tmp" ]; then rm -rf "$tmp"; fi
}
# The signal that stopped setup, as words: "an INT signal", "a TERM signal".
signal_named() {
	case "$signal" in INT) printf '%s\n' 'an INT signal' ;; *) printf 'a %s signal\n' "$signal" ;; esac
}
# stop <reason> [exit status of the step's command]
stop() {
	said=true
	stop_reason=$1
	stop_status=${2:-}
	tell 1
	exit 1
}
# stop_saying <message printed alone> <reason for the stop note> [exit status of the step's command]
stop_saying() {
	stop_message=$1
	shift
	stop "$@"
}

home=${HOME:-}
begin 'reading your access code'
read_setup_code "$@"
code_signature=${code##*.}
[ "$code_signature" != "$code" ] || code_signature=
trap cleanup EXIT
trap 'signal=HUP; exit 1' HUP
trap 'signal=INT; exit 1' INT
trap 'signal=TERM; exit 1' TERM

begin 'finding your home folder'
[ -n "$home" ] || stop 'HOME is not set'
downloads="$home/.mindy/downloads"

begin 'making a temporary folder'
if made=$(mktemp -d 2>&1) && [ -d "$made" ]; then
	tmp=$made
else
	reason_said_by=tool
	reason_said=$(printf '%s\n' "$made" | first_meaningful)
	case "$reason_said" in
		mktemp:*) if write_refused "$reason_said"; then stop_saying "$temporary_file_message" "$reason_said"; fi ;;
	esac
	stop "$reason_said"
fi

begin 'checking for installed memory'
capture_registered=false
for registration in "$HOME/Library/Application Support/MINDY/memories/"*.json; do
 if [ -f "$registration" ] && [ ! -L "$registration" ] && grep -q '"role"[[:space:]]*:[[:space:]]*"capture"' "$registration"; then capture_registered=true; break; fi
done
[ "$capture_registered" = true ] || stop_saying "$memory_first_message" 'no capture memory is registered on this Mac'

begin "checking MINDy's setup server for the latest release"
packument="$tmp/packument.json"
# Establish that Setup can create the response file before asking curl to write to it.
if packument_error=$( { : >"$packument"; } 2>&1 ); then :; else stop "$packument_error" "$?"; fi
if status=$(gate_curl -sS -H 'Accept: application/json' -o "$packument" -w '%{http_code}' 'https://gate.mindy.build/mindy' 2>"$tmp/curl-packument.err"); then :; else
	stop_for_curl "$?" "$tmp/curl-packument.err"
fi
[ "$status" = 200 ] || stop_for_status "$status" "$packument"
# A 200 answer that is not MINDY's release list at all, such as a Wi-Fi sign-in page, says so.
if ! grep -q '"dist-tags"[[:space:]]*:' "$packument" 2>/dev/null; then
	answer_start=$(reason_of "$packument")
	if [ -n "$answer_start" ]; then stop "the answer is not MINDy's release list; it begins: $answer_start"; fi
	stop 'the answer was empty'
fi

tags=$(sed -n 's/.*"dist-tags"[[:space:]]*:[[:space:]]*{\([^}]*\)}.*/\1/p' "$packument" | head -n 1)
version=$(printf '%s\n' "$tags" | sed -n 's/.*"latest"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)
[ -n "$version" ] || stop "the setup server's answer names no latest release"
version_entry=$(sed -n "s/.*\"$version\"[[:space:]]*:[[:space:]]*{\([^}]*\)}.*/\1/p" "$packument" | head -n 1)
integrity=$(printf '%s\n' "$version_entry" | sed -n 's/.*"integrity"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)
case "$integrity" in sha512-*) ;; *) stop "the setup server's answer for MINDy $version has no sha512 integrity value" ;; esac

begin 'checking which MINDy is already here'
if [ -f "$active" ]; then active_version=$(sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$active" | head -n 1); fi
action=install
if [ -n "$active_version" ]; then
 action=update
 details_not_taken_ending="$details_not_taken_ending Open your MINDy folder and type /bwmteam if you need help."
 # The unsigned stop's retry may not be enough either, and an update has /bwmteam. The other two
 # unsent causes already tell the member to message us in the group.
 unsigned_unsent_message="$unsigned_unsent_message Open your MINDy folder and type /bwmteam if you need help."
fi
 # The engine's repair asks the person's Codex which hooks it sees, when the installed version brings ours. A chosen repair
 # has looked for no app yet. A stop inside this search ends the search alone, and the repair goes on without Codex.
 find_codex_for_repair() {
  [ "$codex_probes" = 'not looked up yet' ] && [ -f "$materialized/components/mindy-engine/mindy-install/codex-hooks-lay.ts" ] || return 0
  case "$(/usr/bin/plutil -extract harnesses json -o - "$active" 2>/dev/null)" in *'"codex"'*) ;; *) return 0 ;; esac
  (
   stop() { exit 1; }
   find_app_command codex
   printf '%s\n' "$codex_command" >"$tmp/codex-command.txt"
  ) || :
  codex_command=$(cat "$tmp/codex-command.txt" 2>/dev/null) || codex_command=
 }
 repair_install_record() {
  begin 'setting up MINDy on this computer'
  # Its stop note and report keep the path of the person's hooks.json on this Mac, as the update's do below.
  MINDY_INSTALLER_REPORTS=1; MINDY_SETUP_KEEPS_HOOKS_FILE=1; export MINDY_INSTALLER_REPORTS MINDY_SETUP_KEEPS_HOOKS_FILE
  # The folder's own signed selection supplies the interpreter and repair command.
  materialized=$(active_materialized_release 2>&1) || stop "$materialized" "$?"
  repair_bun=$(bundled_release_bun "$materialized" 2>&1) || stop "$repair_bun" "$?"
  find_codex_for_repair
  if MINDY_SETUP_CODEX="$codex_command" "$repair_bun" "$materialized/components/mindy-engine/mindy-install/delivery-cli.ts" --repair-install-record --client-root "$client_root" >"$tmp/record-repair.out" 2>&1; then :; else
   hooks_moment=repair
   read_hooks_stop "$tmp/record-repair.out"
   said_by engine "$tmp/record-repair.out"
   stop "$(reason_of "$tmp/record-repair.out")"
  fi
  codex_hooks=$(codex_hooks_word "$tmp/record-repair.out")
  apps_not_added=$(/usr/bin/sed -n 's/.*"appsNotAdded":"\([a-z-]*\)".*/\1/p' "$tmp/record-repair.out" | /usr/bin/head -n 1)
  finished_update=false
  if grep -q '"finishedUpdate":true' "$tmp/record-repair.out" 2>/dev/null; then finished_update=true; fi
 }
# The engine's word about our Codex hooks, from its receipt or its repair: trusted, not-trusted, switched-off, not-listed or unknown.
# Nothing from a version that doesn't bring them, or when MINDy isn't in Codex.
codex_hooks_word() { /usr/bin/sed -n 's/.*"codexHooks":"\([a-z-]*\)".*/\1/p' "$1" | /usr/bin/head -n 1; }
# Claude keeps running the plugin copy it loaded until it quits, so a member whose copy changed
# is told to quit Claude fully, not only to start a new chat. $1 is update or repair.
say_quit_claude_fully() {
 printf '%s\n' 'Now quit Claude fully, so it loads the current MINDy.' \
  'In the Claude app, press Command-Q.' \
  "In Terminal, type /exit in every Claude Code session that was open before this $1." \
  'Then open Claude again in your MINDy folder and start a new chat.'
}
# The last lines of every finished step in the ChatGPT app and Codex. The person must read them, so setup prints them
# itself. The /install-bwm skill has the same lines for a Codex-marked host, and a test holds them the same. The sentence
# about the safety check goes by the engine's word: with nothing left to switch on, nothing is said. When Codex lists no
# hook of ours, one sentence takes the place of both, the app's first line and the terminal's last.
say_codex_next_lines() {
 if [ "$setup_app" = codex ]; then
  hooks_not_listed='MINDy'\''s safety check isn'\''t on in the ChatGPT app or Codex, so MINDy won'\''t check commands there. They don'\''t list MINDy'\''s hooks. If this computer belongs to a company, its rules may allow only the company'\''s own hooks, and the person who looks after it can tell you. For other help, open https://install.mindy.build/help'
  printf '%s\n' 'If you are in the ChatGPT app:'
  case "$codex_hooks" in
   # Every update of a version without our lines switches the safety check off again.
   '') printf '%s\n' "MINDy's safety check works in the ChatGPT app only after you switch it on, and each update switches it off again. To switch it on, click your account name at the bottom left of the app, then Settings. Type hook in the search box and click Hooks. If Build With MINDy says \"need review\", click it, then Trust all. The app warns that hooks may be unsafe. The ones listed there are MINDy's own." ;;
   trusted|switched-off) ;;
   not-listed) [ -z "${CODEX_INTERNAL_ORIGINATOR_OVERRIDE:-}" ] || printf '%s\n' "$hooks_not_listed" ;;
   *) printf '%s\n' "MINDy's safety check works in the ChatGPT app only after you switch it on. You do this once, and it stays on when MINDy updates. Click your account name at the bottom left of the app, then Settings. Type hook in the search box and click Hooks. If User config says \"need review\", click it. MINDy's own hooks are listed there. If you've added hooks of your own, they're in the same list, so check you're happy with those too. Then click Trust all. The app warns that hooks may be unsafe." ;;
  esac
  printf '%s\n' 'Click Plugins in the sidebar, then click the round-arrows button beside Search plugins. Next, look at the top left of the app: if it says ChatGPT, click it and choose Codex. Then click New chat and type $mindysetup' \
   'In other apps, start a new chat and type $mindysetup'
  # Codex in a terminal asks by itself. The ChatGPT app names itself, and never reads this.
  case "$codex_hooks" in
   ''|trusted|switched-off) ;;
   not-listed) [ -n "${CODEX_INTERNAL_ORIGINATOR_OVERRIDE:-}" ] || printf '%s\n' "$hooks_not_listed" ;;
   # Codex didn't say whether the click was made already, so it may not ask.
   unknown) [ -n "${CODEX_INTERNAL_ORIGINATOR_OVERRIDE:-}" ] || printf '%s\n' 'If Codex says "Hooks need review" the next time you type codex, choose "Trust all and continue". You do this once, and it stays on when MINDy updates. If you'\''ve added hooks or plugins of your own, choose "Review hooks" instead, check you'\''re happy with those too, then press t to trust them all and Esc to close the list.' ;;
   *) [ -n "${CODEX_INTERNAL_ORIGINATOR_OVERRIDE:-}" ] || printf '%s\n' 'The next time you type codex, it says "Hooks need review". Choose "Trust all and continue". You do this once, and it stays on when MINDy updates. If you'\''ve added hooks or plugins of your own, choose "Review hooks" instead, check you'\''re happy with those too, then press t to trust them all and Esc to close the list.' ;;
  esac
 fi
}

# Enrol only the apps whose command is on this Mac: the install runs `claude --version` or
# `codex --version` for each one it registers. Setup checks both app commands before selecting them.
# An update keeps the apps recorded when MINDY was installed, and adds only an app that is on this
# Mac now and that MINDY is not yet set up in (see the check just below).
begin 'checking which apps are on this computer'
# Each app's command is looked for where that app installs it, not only on PATH, because the shell
# that runs setup is the shell of whichever app the member typed the command in, and the other app's
# command may not be on its PATH. This one lookup is used for a first install, an update and an add.
# Claude Code: on PATH, then ~/.local/bin/claude (its own installer's place, which a Terminal's PATH
# usually holds and Claude Code's shell may not), then ~/.claude/local/claude (its earlier place).
# Codex, the ChatGPT app: on PATH, then CODEX_CLI_PATH, which the app sets to its own copy of codex,
# then the ChatGPT and earlier Codex bundle locations under /Applications and ~/Applications.
# Check each candidate before passing bare app names to the engine. No app output is relayed.
# Each probe has ten seconds (probe_seconds), including a command that never returns. Cancel the timer on success.
app_probe() {
 # macOS /bin/sh's monitor mode gives each background job its own process group.
 # Turn it off again before waiting so Setup's other commands keep their existing behaviour.
 set -m
 "$@" </dev/null >"$tmp/app-probe.out" 2>"$tmp/app-probe.err" &
 probe_pid=$!
 (
  sleep "$probe_seconds"
  kill -KILL -- "-$probe_pid" 2>/dev/null || :
 ) &
 watchdog_pid=$!
 set +m
 if wait "$probe_pid" 2>/dev/null; then probe_status=0; else probe_status=$?; fi
 stop_app_probe
 if [ "$probe_status" != 0 ]; then
  probe_reason=$(reason_of "$tmp/step.err")
  if temporary_file_error "$probe_reason"; then stop "$probe_reason" "$probe_status"; fi
 fi
}

# Whether Build With MINDy is on in the ChatGPT app and Codex, which share one switch: true, false, or
# nothing when Codex doesn't clearly say. It changes nothing, and a stop inside it ends the reading alone.
# Naming the marketplace keeps Codex from waiting for its remote catalog.
codex_switch() (
 stop() { exit 0; }
 app_probe "$codex_command" plugin list --json --marketplace mindy-marketplace
 [ "$probe_status" = 0 ] || exit 0
 count=$(/usr/bin/plutil -extract installed raw -expect array -o - "$tmp/app-probe.out" 2>/dev/null) || exit 0
 index=0
 while [ "$index" -lt "$count" ]; do
  if [ "$(/usr/bin/plutil -extract "installed.$index.pluginId" raw -o - "$tmp/app-probe.out" 2>/dev/null)" = build-with-mindy@mindy-marketplace ]; then
   /usr/bin/plutil -extract "installed.$index.enabled" raw -expect bool -o - "$tmp/app-probe.out" 2>/dev/null || :
   exit 0
  fi
  index=$((index + 1))
 done
)

# plutil is already used by Setup. Wrap the answer so its root type can be checked too.
# Match the engine's marketplace reader: records, at most one MINDY entry, absolute source.
app_marketplace_shape() {
 { printf '{"answer":'; cat "$tmp/app-probe.out"; printf '}'; } >"$tmp/app-answer.json" || stop "$(reason_of "$tmp/step.err")" "$?"
 list_key=answer
 if [ "$1" = codex ]; then
  [ "$(/usr/bin/plutil -type answer "$tmp/app-answer.json" 2>/dev/null)" = dictionary ] || return 1
  list_key=answer.marketplaces
 fi
 count=$(/usr/bin/plutil -extract "$list_key" raw -expect array -o - "$tmp/app-answer.json" 2>/dev/null) || return 1
 index=0; matches=0
 while [ "$index" -lt "$count" ]; do
  key="$list_key.$index"
  [ "$(/usr/bin/plutil -type "$key" "$tmp/app-answer.json" 2>/dev/null)" = dictionary ] || return 1
  name=$(/usr/bin/plutil -extract "$key.name" raw -o - "$tmp/app-answer.json" 2>/dev/null) || name=
  if [ "$name" = mindy-marketplace ]; then
   matches=$((matches + 1)); [ "$matches" -le 1 ] || return 1
   if [ "$1" = claude ]; then
    source_key="$key.path"
    source_type=$(/usr/bin/plutil -type "$source_key" "$tmp/app-answer.json" 2>/dev/null) || source_type=missing
    case "$source_type" in missing|'(any)') source_key="$key.installLocation" ;; esac
    source=$(/usr/bin/plutil -extract "$source_key" raw -expect string -o - "$tmp/app-answer.json" 2>/dev/null) || return 1
   else
    source_key="$key.root"
    source_type=$(/usr/bin/plutil -type "$key.marketplaceSource" "$tmp/app-answer.json" 2>/dev/null) || source_type=missing
    case "$source_type" in
     dictionary) source_key="$key.marketplaceSource.source" ;;
     missing|'(any)') ;;
     *) source_value=$(/usr/bin/plutil -extract "$key.marketplaceSource" raw -o - "$tmp/app-answer.json" 2>/dev/null) || return 1
        case "$source_type:$source_value" in bool:false|integer:0|float:0|string:) ;; *) return 1 ;; esac ;;
    esac
    source=$(/usr/bin/plutil -extract "$source_key" raw -expect string -o - "$tmp/app-answer.json" 2>/dev/null) || return 1
   fi
   case "$source" in /*) ;; *) return 1 ;; esac
  fi
  index=$((index + 1))
 done
}

# Follow symlinks, including relative targets, without requiring a downloaded runtime.
resolve_app_file() {
 resolved=$1; links=0
 while [ -L "$resolved" ]; do
  links=$((links + 1)); [ "$links" -le 40 ] || { printf '%s' 'unresolved symlink'; return; }
  target=$(readlink "$resolved") || { printf '%s' 'unresolved symlink'; return; }
  case "$target" in /*) resolved=$target ;; *) resolved="${resolved%/*}/$target" ;; esac
 done
 resolved_dir=$(CDPATH= cd -P "${resolved%/*}" && pwd) || return
 printf '%s/%s' "$resolved_dir" "${resolved##*/}"
}

find_app_command() {
 app_found=$(command -v "$1" 2>/dev/null) || app_found=
 app_candidates=$app_found
 if [ "$1" = claude ]; then
  app_candidates="$app_candidates
$home/.local/bin/claude
$home/.claude/local/claude"
 else
  # The program the app names in CODEX_CLI_PATH or, as today's ChatGPT app does, in CODEX_APP_RUNTIME_CLI_PATH.
  for codex_hint in "${CODEX_CLI_PATH:-}" "${CODEX_APP_RUNTIME_CLI_PATH:-}"; do
   case "$codex_hint" in *:*|*'
'*) codex_hint= ;; /*/codex) ;; *) codex_hint= ;; esac
   app_candidates="$app_candidates
$codex_hint"
  done
  # Then the one inside each app, in /Applications and then in ~/Applications before the next: the ChatGPT
  # app's two before the old Codex app's. The same places, in the same order, as the other product's own
  # lookup and its setup: a test holds the three together.
  codex_app_programs='ChatGPT.app/Contents/Resources/codex-cli/CodexCLI.app/Contents/MacOS/codex ChatGPT.app/Contents/Resources/codex-cli/bin/codex Codex.app/Contents/Resources/codex'
  for app_program in $codex_app_programs; do
   for app_folder in /Applications "$home/Applications"; do
    app_candidates="$app_candidates
$app_folder/$app_program"
   done
  done
 fi
 app_command=; app_chosen='none answered'; app_resolved='none answered'; app_probes=; app_seen=
 while IFS= read -r app_candidate; do
  case "$app_candidate" in /*) ;; *) continue ;; esac
  [ -f "$app_candidate" ] && [ -x "$app_candidate" ] || continue
  case "
$app_seen
" in *"
$app_candidate
"*) continue ;; esac
  app_seen="$app_seen
$app_candidate"
  candidate_resolved=$(resolve_app_file "$app_candidate")
  app_probe "$app_candidate" --version
  version_status=$probe_status
  marketplace_status='not run'; shape='not checked'
  if [ "$version_status" = 0 ]; then
   app_probe "$app_candidate" plugin marketplace list --json
   marketplace_status=$probe_status
   shape=invalid
   if [ "$marketplace_status" = 0 ] && app_marketplace_shape "$1"; then shape=valid; fi
  fi
  app_probes="${app_probes:+$app_probes
}$app_candidate -> $candidate_resolved; --version exit $version_status; plugin marketplace list --json exit $marketplace_status; JSON $shape"
  if [ "$version_status" = 0 ] && [ "$marketplace_status" = 0 ] && [ "$shape" = valid ]; then
   app_command=$app_candidate; app_chosen=$app_candidate; app_resolved=$candidate_resolved
   break
  fi
 done <<APP_CANDIDATES || stop "$(reason_of "$tmp/step.err")" "$?"
$app_candidates
APP_CANDIDATES
 [ -n "$app_probes" ] || app_probes='no executable candidate found; probes not run'
 case "$1" in
  claude) claude_command=$app_command; claude_candidate=$app_chosen; claude_resolved=$app_resolved; claude_probes=$app_probes ;;
  codex) codex_command=$app_command; codex_candidate=$app_chosen; codex_resolved=$app_resolved; codex_probes=$app_probes ;;
 esac
}
# Claude Code answers through its command, or through its own records when Setup runs inside the
# Claude app on a Mac with no claude command.
claude_answers() {
 [ -n "$claude_command" ] || { [ "${MINDY_CLAUDE_LOCAL:-}" = 1 ] && ! command -v claude >/dev/null 2>&1; }
}
# The member's files are already repaired when this runs, and nothing here can stop Setup. Only when
# the file repair said the folder Claude runs Build With MINDy from needs putting right is Claude looked
# for. The engine then builds that folder again if it is damaged or missing, which needs no Claude, and
# registers it again only if Claude does not run from it. claude_copy then says what came of it: empty
# when nothing needed doing, replaced, left, or busy when another MINDy change held the lock and nothing was tried.
repair_claude_copy() {
 claude_copy=
 grep -qx 'claude-plugin-copy-mismatched' "$tmp/record-repair.out" || return 0
 if [ "$claude_probes" = 'not looked up yet' ]; then
  # A chosen repair has looked for no app yet. A stop inside this search ends the search alone.
  (
   stop() { exit 1; }
   find_app_command claude
   printf '%s\n' "$claude_command" >"$tmp/claude-command.txt"
   printf '%s\n' "$claude_probes" >"$tmp/claude-probes.txt"
  ) || :
  claude_command=$(cat "$tmp/claude-command.txt" 2>/dev/null) || claude_command=
  claude_probes=$(cat "$tmp/claude-probes.txt" 2>/dev/null) || claude_probes='the search did not finish'
  if [ -n "$claude_command" ] && [ "$(command -v claude 2>/dev/null)" != "$claude_command" ]; then
   PATH="${claude_command%/*}:$PATH"; export PATH
  fi
 fi
 without_claude=--without-claude
 if claude_answers; then without_claude=; fi
 if "$repair_bun" "$materialized/components/mindy-engine/mindy-install/delivery-cli.ts" --repair-claude-plugin-copy --client-root "$client_root" ${without_claude:+"$without_claude"} >"$tmp/claude-copy.out" 2>&1; then
  if grep -qx 'claude-plugin-copy-replaced' "$tmp/claude-copy.out"; then claude_copy=replaced; fi
  return 0
 else stop_status=$?; fi
 claude_copy=left
 stop_reason=$(reason_of "$tmp/claude-copy.out")
 case "$stop_reason" in *TRANSITION_CONFLICT*) claude_copy=busy ;; esac
 # The details reach us as a stop's do, without showing the member a stop.
 stop_reason="Claude's copy of Build With MINDy could not be replaced: $stop_reason"
 stop_time
 if keep_stop 0; then note_kept=true; else note_kept=false; fi
 send_stop_report || :
}
say_claude_copy_left() {
 claude_copy_next="Open a new Claude Code chat in your MINDy folder, $start_mindy_in_claude_code with your access code and choose repair."
 # Already inside Claude Code, the same repair would end the same way.
 if [ "$setup_app" = claude-code ] && [ "$claude_copy" = left ]; then claude_copy_next="Type /bwmteam and tell us, and we'll sort it."; fi
 printf '%s\n' "I repaired the MINDy files on this computer, but I couldn't replace the copy of MINDy that Claude uses. $claude_copy_next"
}

say_reports_still_off() {
 if mindy_reports_set_off "$home"; then
  printf '%s\n' 'Build With MINDy reports are still off, as you set them before. To send them again, type /myreportson.' | for_the_app
 fi
}
apps_prepared=false
finish_preparing_app_commands() {
 # The selected folder must precede any rejected stand-in for the engine's bare commands.
 for app_command_found in "$claude_command" "$codex_command"; do
  [ -n "$app_command_found" ] || continue
  # Keep a command that already resolves correctly in place. Re-prepending its shared bin
  # could otherwise put the other app's rejected stand-in back ahead of its chosen file.
  if [ "$(command -v "${app_command_found##*/}" 2>/dev/null)" != "$app_command_found" ]; then
   PATH="${app_command_found%/*}:$PATH"
   export PATH
  fi
 done
 # Two selected folders may each contain a rejected copy of the other app. If the final PATH
 # shadows either choice, expose only the chosen files together in a private first folder.
 app_path_conflict=false
 for app_command_found in "$claude_command" "$codex_command"; do
  [ -n "$app_command_found" ] || continue
  [ "$(command -v "${app_command_found##*/}" 2>/dev/null)" = "$app_command_found" ] || app_path_conflict=true
 done
 if [ "$app_path_conflict" = true ]; then
  mkdir -m 700 "$tmp/app-commands"
  for app_command_found in "$claude_command" "$codex_command"; do
   [ -n "$app_command_found" ] || continue
   ln -s "$app_command_found" "$tmp/app-commands/${app_command_found##*/}"
  done
  PATH="$tmp/app-commands:$PATH"; export PATH
 fi
 # Check all choices after PATH is complete, including the private symlinks when needed.
 for app_command_found in "$claude_command" "$codex_command"; do
  [ -n "$app_command_found" ] || continue
  app_bare=$(command -v "${app_command_found##*/}" 2>/dev/null) || app_bare=
  [ -n "$app_bare" ] && [ "$(resolve_app_file "$app_bare")" = "$(resolve_app_file "$app_command_found")" ] || stop 'a selected app command is shadowed after preparing PATH'
 done
 claude_ready=false; codex_ready=false
 if claude_answers; then claude_ready=true; fi
 [ -z "$codex_command" ] || codex_ready=true
 apps_prepared=true
}
prepare_enrolled_app_commands() {
 [ "$apps_prepared" = false ] || return 0
 case " $harness_list " in *' claude-code '*) find_app_command claude ;; esac
 case " $harness_list " in *' codex '*) find_app_command codex ;; esac
 finish_preparing_app_commands
}
assert_recorded_apps_ready() {
 for app in claude-code codex; do
  case "$1" in *\"$app\"*) ;; *) continue ;; esac
  ready=$claude_ready; member_app='Claude Code'
  start_that_app=$start_mindy_in_claude_code
  if [ "$app" = codex ]; then ready=$codex_ready; member_app=ChatGPT; start_that_app=$start_mindy_in_the_chatgpt_app; fi
  if [ "$ready" = false ]; then
   if [ "$cmux_presence" = present ]; then
    app_stop_message="I couldn't continue with MINDy because $member_app isn't answering as needed. Open Claude Code or ChatGPT outside cmux, for example by starting Claude Code from Apple's Terminal app. Then $start_mindy_in_claude_code in Claude Code or \$install-bwm in ChatGPT, with your access code, and choose the same step again."
   else
    app_stop_message="I couldn't continue with MINDy because $member_app isn't answering as needed. Install or update $member_app, open it again, then $start_that_app with your access code and choose the same step again. $(printf '%s\n' 'If it still stops, open your MINDy folder and type /bwmteam for help.' | for_the_app)"
   fi
   stop "recorded app $app has no candidate answering version and marketplace-list checks"
  fi
 done
}
# The apps the active release was chosen for, matching finishAddingToApps: active.harnesses when listed,
# else both apps (which delivery-executor omits from active-release.json when both are selected).
active_enrolled_harnesses() {
 enrolled_json=$(sed -n 's/.*"harnesses"[[:space:]]*:[[:space:]]*\[\([^]]*\)\].*/\1/p' "$active" | head -n 1)
 [ -n "$enrolled_json" ] || enrolled_json='"claude-code" "codex"'
 harness_list=
 case "$enrolled_json" in *'"claude-code"'*) harness_list='claude-code' ;; esac
 case "$enrolled_json" in *'"codex"'*) harness_list="${harness_list:+$harness_list }codex" ;; esac
}
finish_apps=
finish_adding_to_apps() {
 [ -n "$apps_not_added" ] || return 0
 begin 'checking which apps are on this computer'
 active_enrolled_harnesses
 prepare_enrolled_app_commands
 assert_recorded_apps_ready "$enrolled_json"
 if [ -n "$codex_command" ]; then
  case " $harness_list " in *' codex '*) codex_was=$(codex_switch) || codex_was= ;; esac
 fi
 begin 'installing MINDy'
 finish_apps="$tmp/finish-apps.out"
 if MINDY_INSTALLER_REPORTS=1 MINDY_SETUP_KEEPS_HOOKS_FILE=1 MINDY_SETUP_CODEX="$codex_command" "$repair_bun" "$materialized/components/mindy-engine/mindy-install/delivery-cli.ts" --finish-adding-to-apps --client-root "$client_root" >"$finish_apps" 2>&1; then :; else
  finish_apps_status=$?
  hooks_moment=apps
  read_hooks_stop "$finish_apps"
  said_by engine "$finish_apps"
  stop "$(reason_of "$finish_apps")" "$finish_apps_status"
 fi
 finish_codex_hooks=$(codex_hooks_word "$finish_apps")
 [ -z "$finish_codex_hooks" ] || codex_hooks=$finish_codex_hooks
}
# Route a finished cut-off install or update into the main closing lines below, so every app receives its real result.
route_cut_off_finish() {
 if [ "$apps_not_added" = update ] || { [ "$finished_update" = true ] && [ "$chosen_action" != add-app ]; }; then
  if [ -z "$apps_not_added" ]; then
   finished=true
   repair_claude_copy
   case "$claude_copy" in left|busy) say_claude_copy_left; say_reports_still_off; exit 0 ;; esac
   active_enrolled_harnesses
  fi
  cut_off_finished=true
  action=update
  active_version=cut-off-prior
  engine="$materialized/components/mindy-engine/mindy-install"
  install=$finish_apps
  lay="$tmp/record-repair.out"
  return 0
 elif [ "$apps_not_added" = first-install ]; then
  cut_off_finished=true
  action=install
  claude_update=false
  engine="$materialized/components/mindy-engine/mindy-install"
  install=$finish_apps
  lay="$tmp/record-repair.out"
  return 0
 fi
 return 1
}
cut_off_finished=false
apps_not_added=
finished_update=false
claude_update=false
if [ "$setup_app" = claude-code ] && [ "$chosen_action" = update ]; then claude_update=true; fi
# A chosen repair of the current release restores local files and the install record, and checks the
# folder Claude runs Build With MINDy from. Only one that needs putting right makes Setup look for
# Claude, only a version that brings our Codex hooks makes it look for Codex, and only a setup cut
# off before adding MINDy to its apps looks for those apps. Any other repair runs no app.
if [ "$chosen_action" = repair ] && [ "$active_version" = "$version" ]; then
 repair_install_record
 finish_adding_to_apps
 if ! route_cut_off_finish; then
  finished=true
  repair_claude_copy
  case "$claude_copy" in left|busy) say_claude_copy_left; say_reports_still_off; exit 0 ;; esac
  if [ "$setup_app" = claude-code ]; then
   printf '%s\n' 'I repaired the MINDy files and install record on this computer. MINDy is up to date.'
   if [ "$claude_copy" = replaced ]; then say_quit_claude_fully repair
   else printf '%s\n' 'Start a new session in the app you set up.'; fi
  else
   printf '%s\n' 'I repaired the MINDy files and install record on this computer. MINDy is up to date.'
   if [ "$claude_copy" = replaced ]; then say_quit_claude_fully repair; fi
  fi
  say_reports_still_off
  say_codex_next_lines
  exit 0
 fi
fi

if [ "$cut_off_finished" = false ]; then
find_app_command claude
find_app_command codex
finish_preparing_app_commands

# Collect recorded apps before deciding whether this run only repairs the install record.
begin 'checking which apps are on this computer'
recorded_apps=
if [ "$action" = update ]; then
 recorded_apps=$(sed -n 's/.*"harnesses"[[:space:]]*:[[:space:]]*\[\([^]]*\)\].*/\1/p' "$active" | head -n 1)
 recorded_verifier=$(sed -n 's/.*"harnessIds"[[:space:]]*:[[:space:]]*\[\([^]]*\)\].*/\1/p' "$client_root/.mindy/update-verifier.json" 2>/dev/null | head -n 1)
 recorded_apps="$recorded_apps $recorded_verifier"
fi
if [ "$active_version" = "$version" ]; then
	# The latest release is already here. Use the verifier when the receipt predates app lists.
	# Each answering app on this Mac that is not recorded gets MINDY
	# by the same steps as an update, with that app added to the ones recorded. With nothing to add,
	# setup says MINDY is already installed and does nothing else.
	set_up_list=
	case "$recorded_apps" in *'"claude-code"'*) set_up_list='claude-code' ;; esac
	case "$recorded_apps" in *'"codex"'*) set_up_list="${set_up_list:+$set_up_list }codex" ;; esac
	adding_an_app=false
	for app in claude-code codex; do
		app_command=$claude_command
		if [ "$app" = codex ]; then app_command=$codex_command; fi
		case " $set_up_list " in
			*" $app "*) harness_list="${harness_list:+$harness_list }$app" ;;
			*) if { [ "$app" = claude-code ] && [ "$claude_ready" = true ]; } || { [ "$app" = codex ] && [ "$codex_ready" = true ]; }; then harness_list="${harness_list:+$harness_list }$app"; adding_an_app=true; fi ;;
		esac
	done

	if [ "$adding_an_app" = false ]; then
		repair_install_record
		finish_adding_to_apps
		if ! route_cut_off_finish; then
			finished=true
			repair_claude_copy
			case "$claude_copy" in left|busy) say_claude_copy_left; say_reports_still_off; exit 0 ;; esac
			if [ "$claude_update" = true ]; then printf '%s\n' 'MINDy is already up to date.'
			else printf '%s\n' "The latest version of MINDy is installed."; fi
			if [ "$claude_copy" = replaced ]; then say_quit_claude_fully update; fi
			say_reports_still_off
			say_codex_next_lines
			exit 0
		fi
	fi
fi
fi

if [ "$cut_off_finished" = false ]; then
# Updates and add-app transactions must retain every recorded app. A local-only repair has
# already finished above, before this check (and a chosen current repair before discovery).
if [ "$action" = update ]; then
 assert_recorded_apps_ready "$recorded_apps"
fi

begin 'checking which apps are on this computer'
if [ "$action" = update ] && [ -z "$harness_list" ]; then
 case "$recorded_apps" in *'"claude-code"'*) harness_list='claude-code' ;; esac
 case "$recorded_apps" in *'"codex"'*) harness_list="${harness_list:+$harness_list }codex" ;; esac
 # A chosen add-app also works when a newer release is available.
 if [ "$chosen_action" = add-app ]; then
  harness_list=
  [ "$claude_ready" = false ] || harness_list=claude-code
  [ "$codex_ready" = false ] || harness_list="${harness_list:+$harness_list }codex"
 fi
fi
if [ -z "$harness_list" ]; then
 [ "$claude_ready" = false ] || harness_list=claude-code
 [ "$codex_ready" = false ] || harness_list="${harness_list:+$harness_list }codex"
fi
harnesses_checked=true
if [ -z "$harness_list" ]; then
 app_stop_message="Sorry, setup stopped because neither Claude Code nor ChatGPT is answering as needed."
 app_stop_next="Update the app you want to use, then $start_mindy_in_claude_code in Claude or \$install-bwm in the ChatGPT app, with your access code."
 stop 'neither claude nor codex has a candidate answering version and marketplace-list checks'
fi
set --
for harness in $harness_list; do set -- "$@" --harness "$harness"; done

# An update to another version first looks at the free room, before anything is downloaded. At its most an update took
# 509 MB on a Mac and 673 MB on a PC (measured 27 December 2026), and setup asks for 1 GB on each disk that holds a part:
# the one with the MINDy folder, and the ones with the temporary folders of setup and of the engine. A first install, and an
# update check or an added app that brings no other version, are never asked. A chosen repair is never asked either, also
# when it brings a newer version: it can be the only way back for somebody whose MINDy doesn't start. This look never stops
# an update by its own fault: when the room can't be read, or the reading takes too long, the update goes on.
update_room=1000000000
# macOS's own number for room it gives to something important, which counts what macOS clears by itself.
important_room='ObjC.import("Foundation"); function run(paths) { const room = Ref(); $.NSURL.fileURLWithPath(paths[0]).getResourceValueForKeyError(room, "NSURLVolumeAvailableCapacityForImportantUsageKey", null); return String(ObjC.unwrap(room[0])); }'
# The disks with too little room, as words for the stop note. Nothing when there is enough or when it can't be told.
# A disk's room is the larger of what df says and macOS's own number: that one can be 0 on a second disk with plenty of room.
disks_short_of_room() (
 stop() { exit 0; }
 disks=; short=
 for room_folder in "$client_root" "$tmp" "${TMPDIR:-/tmp}"; do
  [ -d "$room_folder" ] || continue
  app_probe /bin/df -Pk "$room_folder"
  [ "$probe_status" = 0 ] || exit 0
  # The free kilobytes, then where the disk is. A disk's name can hold spaces, so both are found from the column with the %.
  disk=$(awk 'NR == 2 { for (i = 4; i < NF; i++) if ($i ~ /^[0-9]+%$/ && $(i - 1) ~ /^[0-9]+$/) { print $(i - 1), substr($0, index($0, $i) + length($i) + 1); exit } }' "$tmp/app-probe.out") || exit 0
  [ -n "$disk" ] || exit 0
  case "$disks" in *"[${disk#* }]"*) continue ;; esac
  disks="$disks[${disk#* }]"
  room=$((${disk%% *} * 1024))
  [ "$room" -lt "$update_room" ] || continue
  app_probe /usr/bin/osascript -l JavaScript -e "$important_room" "$room_folder"
  [ "$probe_status" = 0 ] || exit 0
  important=$(cat "$tmp/app-probe.out") || exit 0
  case "$important" in ''|*[!0-9]*) exit 0 ;; esac
  [ "$important" -le "$room" ] || room=$important
  [ "$room" -lt "$update_room" ] || continue
  if [ "$room_folder" = "$client_root" ]; then room_holds='MINDy folder'; else room_holds='temporary folder'; fi
  short="${short:+$short and }$room bytes on the disk with the $room_holds"
 done
 printf '%s\n' "$short"
)
# The installed version clears MINDy's old versions, as the end of an update does. A version from before it could do that
# doesn't name the option in its own file, and is never started for it. What came of it is words for the stop note.
clear_old_versions() (
 stop() { exit 0; }
 old_release=$(active_materialized_release 2>/dev/null) || { printf '%s\n' 'not cleared, because the installed version was not found'; exit 0; }
 old_cli="$old_release/components/mindy-engine/mindy-install/delivery-cli.ts"
 grep -q -e '--clear-old-versions' "$old_cli" 2>/dev/null || { printf '%s\n' "not cleared, because the installed version can't do that yet"; exit 0; }
 old_bun=$(bundled_release_bun "$old_release" 2>/dev/null) || { printf '%s\n' 'not cleared, because the installed version has no runtime'; exit 0; }
 # The clear-out ends by itself after 30 seconds.
 probe_seconds=60
 app_probe "$old_bun" "$old_cli" --clear-old-versions --client-root "$client_root"
 if [ "$probe_status" = 0 ]; then reason_of "$tmp/app-probe.out"
 else printf 'the clear-out stopped with exit status %s: %s\n' "$probe_status" "$(reason_of "$tmp/app-probe.err")"; fi
)
stop_when_short_of_room() {
 short_of_room=$(disks_short_of_room) || short_of_room=
 [ -n "$short_of_room" ] || return 0
 old_versions=$(clear_old_versions) || old_versions='not known'
 short_of_room=$(disks_short_of_room) || short_of_room=
 [ -n "$short_of_room" ] || return 0
 step='checking the free space for the update'
 details_sent_ending=$same_step_sent_ending
 details_not_taken_ending=$same_step_not_taken_ending
 stop "an update needs $update_room bytes free, and there are $short_of_room; old versions: $old_versions"
}
if [ "$action" = update ] && [ "$chosen_action" != repair ] && [ "$active_version" != "$version" ]; then stop_when_short_of_room; fi

# Read before the update starts, because it always leaves Build With MINDy on in Codex.
[ -z "$codex_command" ] || codex_was=$(codex_switch) || codex_was=

begin 'preparing the Build With MINDy install package'
mkdir -p "$downloads"
version_dir="$downloads/$version"
if [ ! -d "$version_dir" ]; then mkdir -p "$version_dir"; created_version_dir=true; fi
archive="$version_dir/mindy.tgz"
if status=$(gate_curl -sS -o "$archive" -w '%{http_code}' "https://gate.mindy.build/mindy/-/mindy-$version.tgz" 2>"$tmp/curl-archive.err"); then :; else
	stop_for_curl "$?" "$tmp/curl-archive.err"
fi
if [ "$status" != 200 ]; then
	head -c 4096 "$archive" >"$tmp/download-answer.out" 2>/dev/null || :
	stop_for_status "$status" "$tmp/download-answer.out"
fi

begin 'checking the install package'
actual=$(shasum -a 512 "$archive" 2>"$tmp/shasum-archive.err" | sed 's/[[:space:]].*$//')
expected=$(printf '%s\n' "${integrity#sha512-}" | openssl base64 -d -A 2>"$tmp/openssl-base64.err" | od -An -tx1 2>"$tmp/od.err" | tr -d ' \n')
if [ -z "$expected" ]; then
	decode_reason=$(reason_of "$tmp/openssl-base64.err" "$tmp/od.err")
	[ -n "$decode_reason" ] || decode_reason="the setup server's sha512 integrity value could not be decoded"
	stop "$decode_reason"
fi
# An empty digest means shasum itself failed on this Mac, which says nothing about the download.
[ -n "$actual" ] || stop "$(reason_of "$tmp/shasum-archive.err")"
[ "$actual" = "$expected" ] || stop "the install package's sha512 digest does not match the setup server's integrity value"

begin 'unpacking the install package'
mkdir -p "$tmp/unpacked"
if tar -xzf "$archive" -C "$tmp/unpacked" 2>"$tmp/tar.err"; then :; else tar_status=$?; said_by tool "$tmp/tar.err"; stop "$(reason_of "$tmp/tar.err")" "$tar_status"; fi

begin 'checking the install package is a signed MINDy release'
release="$tmp/unpacked/package/release"
key="$plugin_root/keys/mindy-release-signature.pem"
[ -f "$release/release-signature.sig" ] && [ -f "$release/release-signature.json" ] || stop_saying "$unsigned_message" 'the download has no release signature'
if openssl dgst -sha256 -verify "$key" -signature "$release/release-signature.sig" "$release/release-signature.json" >"$tmp/openssl-verify.out" 2>"$tmp/openssl-verify.err"; then :; else
	verify_status=$?
	# Only openssl's own verdict means the signature does not verify: LibreSSL, macOS's openssl, says
	# "Error Verifying Data" and OpenSSL 3 says "Verification failure". Anything else is openssl
	# failing to run the check on this Mac.
	if grep -qi -e 'verification failure' -e 'error verifying data' "$tmp/openssl-verify.out" "$tmp/openssl-verify.err" 2>/dev/null; then
		stop_saying "$unsigned_message" "$(reason_of "$tmp/openssl-verify.err" "$tmp/openssl-verify.out")" "$verify_status"
	fi
	stop "$(reason_of "$tmp/openssl-verify.err" "$tmp/openssl-verify.out")" "$verify_status"
fi
manifest_file_digest=$(shasum -a 256 "$release/release-manifest.json" 2>"$tmp/shasum-manifest.err" | sed 's/[[:space:]].*$//')
[ -n "$manifest_file_digest" ] || stop "$(reason_of "$tmp/shasum-manifest.err")"
signed_manifest_file_digest=$(sed -n 's/.*"manifestFileDigest"[[:space:]]*:[[:space:]]*"sha256:\([^"]*\)".*/\1/p' "$release/release-signature.json" | head -n 1)
[ -n "$signed_manifest_file_digest" ] && [ "$manifest_file_digest" = "$signed_manifest_file_digest" ] || stop_saying "$unsigned_message" 'the release manifest does not match its signature'

begin "checking this computer's chip"
machine=$(uname -m 2>"$tmp/uname.err")
case "$machine" in arm64) arch=arm64;; x86_64) arch=x64;; *) stop "this computer reports its chip as ${machine:-nothing}";; esac

begin 'checking the install package is a signed MINDy release'
bun="$release/components/mindy-bun-runtime/darwin-$arch/bun"
runtime_component=$(sed -n 's/.*"componentId"[[:space:]]*:[[:space:]]*"mindy-bun-runtime"\(.*\)/\1/p' "$release/release-manifest.json" | sed 's/"componentId".*//')
runtime_entry=$(printf '%s\n' "$runtime_component" | sed -n "s|.*\({[^{}]*\"path\"[[:space:]]*:[[:space:]]*\"darwin-$arch/bun\"[^{}]*}\).*|\1|p" | head -n 1)
manifest_bun_digest=$(printf '%s\n' "$runtime_entry" | sed -n 's/.*"fileDigest"[[:space:]]*:[[:space:]]*"\(sha256:[^"]*\)".*/\1/p' | head -n 1)
[ -f "$bun" ] || stop_saying "$unsigned_message" "the download has no MINDy runtime for darwin-$arch"
actual_bun_digest="sha256:$(shasum -a 256 "$bun" 2>"$tmp/shasum-bun.err" | sed 's/[[:space:]].*$//')"
[ "$actual_bun_digest" != 'sha256:' ] || stop "$(reason_of "$tmp/shasum-bun.err")"
[ "$actual_bun_digest" = "$manifest_bun_digest" ] || stop_saying "$unsigned_message" 'the MINDy runtime in the download does not match the signed manifest'

begin 'getting MINDy ready to run'
if chmod 700 "$bun" 2>"$tmp/chmod.err"; then :; else chmod_status=$?; said_by tool "$tmp/chmod.err"; stop "$(reason_of "$tmp/chmod.err")" "$chmod_status"; fi

# This verifier belongs to setup, not the download. It loads only Bun built-ins.
# Check the whole engine, including unlisted files, before any downloaded source loads.
if (cd "$tmp" && "$bun" -e '
 const fs = require("node:fs"), path = require("node:path"), crypto = require("node:crypto");
 const [release, componentId, firstScript] = process.argv.slice(1);
 const manifest = JSON.parse(fs.readFileSync(path.join(release, "release-manifest.json"), "utf8"));
 const components = manifest.components.filter(item => item.componentId === componentId);
 if (components.length !== 1 || components[0].representations.length !== 1) process.exit(1);
 const inventory = components[0].representations[0].inventory;
 const expected = new Map();
 for (const entry of inventory) {
  if (typeof entry.path !== "string" || entry.path.includes("\\") || entry.path.split("/").some(part => !part || part === "." || part === "..") || path.isAbsolute(entry.path)) process.exit(1);
  if (!/^sha256:[a-f0-9]{64}$/.test(entry.fileDigest) || expected.has(entry.path)) process.exit(1);
  expected.set(entry.path, entry.fileDigest);
 }
 if (!expected.has(firstScript)) process.exit(1);
 const root = path.join(release, "components", componentId);
 if (!fs.lstatSync(path.join(release, "components")).isDirectory() || !fs.lstatSync(root).isDirectory()) process.exit(1);
 const seen = new Set();
 function walk(directory, prefix) {
  for (const name of fs.readdirSync(directory)) {
   const file = path.join(directory, name), relative = prefix + name, info = fs.lstatSync(file);
   if (info.isDirectory()) { walk(file, relative + "/"); continue; }
   if (!info.isFile() || !expected.has(relative)) process.exit(1);
   const digest = "sha256:" + crypto.createHash("sha256").update(fs.readFileSync(file)).digest("hex");
   if (digest !== expected.get(relative)) process.exit(1);
   seen.add(relative);
  }
 }
 walk(root, "");
 if (seen.size !== expected.size) process.exit(1);
' "$release" mindy-engine mindy-install/delivery-credential-cli.ts) >/dev/null 2>&1; then :; else stop_saying "$unsigned_message" 'the engine files in the download do not match the signed manifest'; fi

engine="$release/components/mindy-engine/mindy-install"
begin 'saving your access code on this computer'
enrol="$tmp/enrol.out"
# No child process argument contains the code. The engine reads it on standard input.
# Older setups need the first line's old spelling. This setup understands both spellings.
if printf '%s\n' "$code" | MINDY_SETUP_REFUSAL_SPELLING=MINDy "$bun" "$engine/delivery-credential-cli.ts" bootstrap-with-code --membership-code-on-stdin --client-root "$client_root" "$@" >"$enrol" 2>&1; then enrol_status=0; else enrol_status=$?; fi
if [ "$enrol_status" != 0 ]; then
	message=$(sed -n '1p' "$enrol")
	# The engine's own sentences, matched exactly. Release 1.0.6 has the older different-code sentence.
	stop_for_gate_sentence "$enrol" "$enrol_status"
	if [ "$message" = "$engine_different_code_sentence_mindy" ] || [ "$message" = "$engine_different_code_sentence" ] || [ "$message" = "$engine_different_code_sentence_before" ]; then stop_saying "$different_code_message" "$message" "$enrol_status"; fi
	# Any other engine stop, its case, its own code such as CREDENTIAL_PLACEMENT_FAILED and its detail
	# included, goes whole to the stop note and the stop report.
	said_by engine "$enrol"
	stop "$(reason_of "$enrol")" "$enrol_status"
fi

MINDY_INSTALLER_REPORTS=1
# This setup keeps the path of the person's hooks.json on this Mac (without_hooks_file), so the engine may name it.
MINDY_SETUP_KEEPS_HOOKS_FILE=1
export MINDY_INSTALLER_REPORTS MINDY_SETUP_KEEPS_HOOKS_FILE
begin 'installing MINDy'
install="$tmp/install.out"
if MINDY_SETUP_REFUSAL_SPELLING=MINDy "$bun" "$engine/delivery-cli.ts" --release-signature "$release/release-signature.json" --release-package "$archive" --operation-id "mindy-setup-$(date +%s)-$$" --action "$action" --client-root "$client_root" >"$install" 2>&1; then :; else
	install_status=$?
	stop_for_gate_sentence "$install" "$install_status"
	install_reason=$(reason_of "$install")
	# Match the terminal error code and the structured provider together, never a
	# historical diagnostic sentence. Keep the complete CLI output for the stop note.
	if head -n 1 "$install" | grep -q '^{"code":"CAPABILITY_UNSUPPORTED",' && grep -q '"providerId":"filesystem.probe-v1"' "$install"; then filesystem_stop=true; fi
	# A chosen repair that brings a newer version keeps setup's general words.
	[ "$chosen_action" = repair ] || read_hooks_stop "$install"
	if grep -q 'MINDY_HOME_RUNTIME_LAY_FAILED' "$install"; then begin 'setting up MINDy on this computer'; fi
	said_by engine "$install"
	stop "$install_reason" "$install_status"
fi
codex_hooks=$(codex_hooks_word "$install")

install_engine_finished=true
begin 'setting up MINDy on this computer'
lay="$tmp/lay.out"
if "$bun" "$engine/home-runtime-lay.ts" "$client_root" >"$lay" 2>&1; then :; else
 lay_status=$?
 said_by engine "$lay"
 stop "$(reason_of "$lay")" "$lay_status"
fi
fi

# Someone whose commands were all stopped may have switched it off to get here, and setup has just switched it on.
say_switched_on_again() {
 [ "$codex_was" = false ] && [ "$(codex_switch)" = true ] || return 0
 printf '%s\n' 'Build With MINDy was switched off in the ChatGPT app and Codex. Setup has switched it on again. If the ChatGPT app still shows it as off, quit the app completely and open it again. If you want it off, click your account name at the bottom left of the ChatGPT app, then Settings, then Plugins.'
}
# Only a member whose update also set up ChatGPT hears about its chats.
say_close_chatgpt_chats() {
 case " $harness_list " in *' codex '*) printf '%s\n' 'Close any ChatGPT chats you opened before this update, then start a new one.' ;; esac
}
finished=true
say_member_messages() {
 if [ "$action" = install ] || { [ "$action" = update ] && [ "$active_version" != "$version" ]; }; then
  if grep -q 'MEMBER_MESSAGES_URL' "$engine/team-replies.ts" 2>/dev/null; then
   printf '%s\n' "Now and then Team MINDy may show you a short message when you start a MINDy session, about MINDy or your membership."
  fi
 fi
}
if [ "$setup_app" = claude-code ] && [ "$chosen_action" = repair ] && [ "$action" = update ]; then
 printf '%s\n' 'I repaired MINDy by updating it to the latest release.'
 say_member_messages
 say_quit_claude_fully update
 say_close_chatgpt_chats
 say_switched_on_again
elif [ "$claude_update" = true ] && [ "$action" = update ]; then
 if [ "$active_version" = "$version" ]; then
  printf '%s\n' 'MINDy is already up to date. I refreshed how MINDy is set up in your apps. Start a new session to use it.'
  say_close_chatgpt_chats
  say_switched_on_again
 else
  printf '%s\n' 'I updated MINDy.'
  say_member_messages
  say_quit_claude_fully update
  say_close_chatgpt_chats
  say_switched_on_again
 fi
else
 printf '%s\n' 'Build With MINDy is now in a folder called mindy in your home folder.'
 member_apps=
 case " $harness_list " in *' claude-code '*) member_apps='Claude Code' ;; esac
 case " $harness_list " in *' codex '*) member_apps="${member_apps:+$member_apps and }ChatGPT" ;; esac
 printf 'I set up MINDy for %s. Follow the next steps below to start using it.\n' "$member_apps"
 if [ "$action" = install ]; then say_member_messages; fi
 say_switched_on_again
 if [ "$action" = update ]; then
  printf '%s\n' 'I updated MINDy. Close any Claude Code or ChatGPT chats opened before this update, then start a new one and follow the next steps below.'
  say_member_messages
  # An update to a newer release that registered Claude too changed the copy Claude has loaded.
  if [ "$active_version" != "$version" ]; then
   case " $harness_list " in *' claude-code '*) say_quit_claude_fully update ;; esac
  fi
 fi
fi
if [ "$action" = install ] && [ "$cut_off_finished" = false ]; then
 for app in claude-code codex; do
  case " $harness_list " in *" $app "*) continue ;; esac
  member_app='Claude Code'; app_probes=$claude_probes
  if [ "$app" = codex ]; then member_app=ChatGPT; app_probes=$codex_probes; fi
  [ "$app_probes" != 'no executable candidate found; probes not run' ] || continue
  printf "I left out %s because it isn't answering as needed. If you want MINDy there later, install or update that app, then $start_mindy with your access code and choose to add MINDy to another app.\n" "$member_app"
 done
fi
# The lay's sentences about a member's own skill that won't start as a command (home-runtime-lay.ts, an
# engine from before them prints none). Each is a member line, relayed with the others.
sed -n 's/^MINDY_MEMBER_SKILL_NOTE //p' "$lay" 2>/dev/null | for_the_app || true
say_reports_still_off
# The engine's receipt says "codexPet":"placed" when MINDY's Codex pet is in the member's pets (an engine
# from before the pet says nothing). The /install-bwm skill tells the member only when this line is printed.
if grep -q '"codexPet":"placed"' "$install" 2>/dev/null; then printf '%s\n' "MINDy's Codex pet is in place."; fi
# In Claude the skill says the safety-check sentence, so it is told which one. In Codex, setup says it itself.
if [ "$setup_app" != codex ]; then
 case "$codex_hooks" in
  '') ;;
  trusted|switched-off) printf '%s\n' "$codex_hooks_need_nothing" ;;
  not-listed) printf '%s\n' "$codex_hooks_not_listed" ;;
  *) printf '%s\n' "$codex_hooks_to_switch_on" ;;
 esac
fi
say_codex_next_lines
