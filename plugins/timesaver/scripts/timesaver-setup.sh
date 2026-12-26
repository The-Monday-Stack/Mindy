#!/bin/sh
set -eu

# Windows, in Git Bash: the same script runs, with the Windows lines below behind this check.
case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) windows=true ;; *) windows=false ;; esac
# Fixed here so that nothing in a person's environment can name another download program. Windows sets its own below.
curl_program=/usr/bin/curl

start='type /install-mts'
capital="$(printf '%s' "$start" | cut -c 1 | tr '[:lower:]' '[:upper:]')$(printf '%s' "$start" | cut -c 2-)"
unsigned="This release is missing a signature that MINDy TimeSaver could verify. Setup stopped before installing anything. Please check that you’re on your usual internet connection, then type /install-mts again."
too_many="MINDy TimeSaver’s install server is pausing requests from this connection after too many attempts in one minute. Please wait a minute, then $start again."
unreachable="Setup couldn’t reach MINDy TimeSaver’s install server. Please check that you’re online, then $start again."
stalled_transfer="The download made no progress for 2 minutes, so setup stopped before installing MINDy TimeSaver. Please check that you’re online, then $start again."
app_stalled="Your app made no progress adding MINDy TimeSaver for 2 minutes. Setup stopped and undid its changes. Please check that you’re online, then $start again."
timeout_retry="Please type /install-mts again. If it stops again, get help at https://install.mindy.build/help."
interrupted="Setup was interrupted. $capital to start again, please."
generic="Please type /install-mts to try setting up TimeSaver again."
update_offer="Would you like me to check for a MINDy TimeSaver update?"
# Deckard's words, 11 December 2026: a repair that put back how the apps find TimeSaver says so.
registration_repaired="I repaired MINDy TimeSaver so your apps can find it again."
# Deckard's words, 26 December 2026, on their way to Mike: the ChatGPT app or the Codex app on "Ask for approval" does not
# let setup replace a saves folder that is already there. Kept here and once in the install-mts skill, held equal by
# setup-chat.test.ts.
ask_for_approval="MINDy TimeSaver can't be set up or updated here while the app is on \"Ask for approval\". Nothing has changed, and your saves are still there. Click Ask for approval under the message box and choose Approve for me. Then type /install-mts again. When setup has finished, you can switch back to Ask for approval."

host_ui() {
 origin=$(printf '%s' "${CODEX_INTERNAL_ORIGINATOR_OVERRIDE:-}" | tr '[:upper:]' '[:lower:]')
 case "$origin" in *chatgpt*) printf '%s' chatgpt-app; return ;; esac
 case "${CODEX_CLI_PATH:-}" in
  */ChatGPT.app/Contents/*) printf '%s' chatgpt-app; return ;;
  */Codex.app/Contents/*) printf '%s' codex-app; return ;;
 esac
 # The ChatGPT app of December 2026 calls itself "Codex Desktop" or "codex_work_desktop"
 # and gives no CODEX_CLI_PATH. It always gives a name and Codex in a terminal gives none,
 # so any name but those of Codex's other programs is the app, a later new name too.
 # Keep in step with inChatGPTApp in runtime/codex-hooks-check.ts.
 case "$origin" in
  ''|codex_vscode|codex-tui|codex_tui|codex_cli_rs|codex_exec) printf '%s' unknown ;;
  *) printf '%s' chatgpt-app ;;
 esac
}
# shown_words: TimeSaver's commands start with / in Claude and with $ in the
# ChatGPT app and Codex. It reads a message about to be shown and swaps the /
# that starts one of TimeSaver's own command names for $ when the app is the
# ChatGPT app or Codex. Claude, or an app not known, gets the text unchanged.
# The same rules as plugin/scripts/shown-commands.ts, in the same words in
# timesaver-setup.sh and bun-runtime.sh: keep the three in step.
shown_words() {
 case "${CLAUDE_CODE_ENTRYPOINT:-}" in desktop|claude-desktop|claude-app) cat; return ;; esac
 if [ -n "${CLAUDECODE:-}${CLAUDE_CODE_SESSION_ID:-}" ]; then cat; return; fi
 if [ -z "${CODEX_THREAD_ID:-}${CODEX_SESSION_ID:-}${CODEX_INTERNAL_ORIGINATOR_OVERRIDE:-}${CODEX_CLI_PATH:-}${CODEX_SANDBOX:-}" ] && { [ -z "${PLUGIN_ROOT:-}" ] || [ -n "${CLAUDE_PROJECT_DIR:-}" ]; }; then cat; return; fi
 LC_ALL=C awk '
  BEGIN { n = split("install-mts mindyend mindyhelp mindyload mindysave mindysearch mindyteam timesaver-off timesaver-on timesaver-remove timesaver-reports-off timesaver-reports-on", names, " ") }
  # A sentence that names Claude says what to type in Claude, so it keeps /.
  function shown(sentence,   out, at, char, k, name, after) {
   if (index(sentence, "Claude")) return sentence
   out = ""
   for (at = 1; at <= length(sentence); at++) {
    char = substr(sentence, at, 1)
    # A / after a letter, digit, _, ., :, /, ~ or - is in a path or a web address.
    if (char == "/" && (at == 1 || !index("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.:/~-", substr(sentence, at - 1, 1)))) {
     for (k = 1; k <= n; k++) {
      name = names[k]; after = substr(sentence, at + 1 + length(name), 1)
      if (substr(sentence, at + 1, length(name)) == name && (after == "" || !index("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-/", after))) { char = "$"; break }
     }
    }
    out = out char
   }
   return out
  }
  # A sentence ends at a full stop, ! or ? followed by spaces or tabs, or at the end of a line.
  {
   line = $0; out = ""
   while (match(line, /[.!?][ \t]+/)) { out = out shown(substr(line, 1, RSTART + RLENGTH - 1)); line = substr(line, RSTART + RLENGTH) }
   print out shown(line)
  }'
}

folder_place() {
 name=${content_root##*/}
 parent=${content_root%/*}
 case "$parent" in
  "$HOME") printf 'in a folder called %s in your home folder' "$name" ;;
  "$HOME/Desktop") printf 'on your Desktop, in a folder called %s' "$name" ;;
  "$HOME/Documents") printf 'in your Documents, in a folder called %s' "$name" ;;
  "$HOME/Library/CloudStorage/GoogleDrive-"*"/My Drive"*)
   inside=${parent#*/My Drive}; inside=${inside#/}
   printf 'in your Google Drive'; [ -z "$inside" ] || printf ', inside %s' "$(printf '%s' "$inside" | sed 's|/|, then |g')"
   printf ', in a folder called %s' "$name" ;;
  "$HOME/Library/CloudStorage/Dropbox"*|"$HOME/Library/CloudStorage/OneDrive"*)
   inside=${parent#"$HOME/Library/CloudStorage/"}; provider=${inside%%/*}
   case "$provider" in Dropbox*) label=Dropbox ;; OneDrive*) label=OneDrive ;; esac
   printf 'in your %s' "$label"; [ "$inside" = "$provider" ] || printf ', inside %s' "$(printf '%s' "${inside#*/}" | sed 's|/|, then |g')"
   printf ', in a folder called %s' "$name" ;;
  "$HOME/Library/Mobile Documents/com~apple~CloudDocs"*)
   inside=${parent#*com~apple~CloudDocs}; inside=${inside#/}
   printf 'in your iCloud Drive'; [ -z "$inside" ] || printf ', inside %s' "$(printf '%s' "$inside" | sed 's|/|, then |g')"
   printf ', in a folder called %s' "$name" ;;
  "$HOME"/*) printf 'in your home folder, inside %s, in a folder called %s' "$(printf '%s' "${parent#"$HOME"/}" | sed 's|/|, then |g')" "$name" ;;
  /Volumes/*) printf 'on %s, in a folder called %s' "$(printf '%s' "${parent#/Volumes/}" | sed 's|/|, then |g')" "$name" ;;
  *) printf 'in a folder called %s, inside %s' "$name" "${parent##*/}" ;;
 esac
}
# Item 2c of the 1.13.4 release ask, Mycroft's words (25 December 2026, on Deckard's yes). Said in Claude, after the
# welcome or setup's own lines, when this run has just put TimeSaver in Codex's plugins, which are the ChatGPT app's
# too, and the ChatGPT app is on this computer. Codex in a terminal, the ChatGPT app itself and a person with only Claude
# read nothing new.
tell_chatgpt_app_hooks() {
 [ "${codex_newly_on:-false}" = true ] && [ "${chatgpt_app_present:-false}" = true ] || return 0
 if ! started_from_claude; then return 0; fi
 printf '%s\n' 'MINDy TimeSaver is in the ChatGPT app too. To let it save long chats there on its own, open the ChatGPT app, click your account name at the bottom left, then Settings. Type hook in the search box and click Hooks. If MINDy TimeSaver says "need review", click it, then Trust all. Then start a new chat there.'
}
# Whether setup was started from Claude, known as shown_words knows it.
started_from_claude() {
 case "${CLAUDE_CODE_ENTRYPOINT:-}" in desktop|claude-desktop|claude-app) return 0 ;; esac
 [ -n "${CLAUDECODE:-}${CLAUDE_CODE_SESSION_ID:-}" ]
}
print_welcome() {
 printf '%s\n' "MINDy TimeSaver is ready. It works in whatever folder you open the app in, and everything goes into one memory. Start a session with /mindyload, and type /mindyend when you finish to save it. TimeSaver saves when you ask it to: simply type /mindyend at the end of a session, or /mindysave to keep the words of a chat. In the ChatGPT app and Codex, it also saves a long chat for you just before the app shortens it, so nothing gets lost. And from what you've saved, it keeps your daily to yearly summaries up to date for you." | shown_words
}

# Use the same installed-record/transaction check as setup, with its existing
# pending writer and chat-keeping stages taking precedence over that record.
help_setup_finished() {
 [ -f "$HOME/.timesaver/install-state.json" ] && [ ! -f "$HOME/.timesaver/install-transaction.json" ] || return 1
 [ ! -f "$HOME/.timesaver/setup-progress.json" ] || return 1
 if [ -f "$HOME/.timesaver/writer/install-change.json" ]; then
  [ -x "$HOME/.timesaver/bin/bun" ] || return 1
  (cd "$HOME/.timesaver" && /usr/bin/env BUN_RUNTIME_TRANSPILER_CACHE_PATH=0 "$HOME/.timesaver/bin/bun" -e '
   const change = await Bun.file(process.argv[1]).json();
   process.exit(change.setupPending === true ? 1 : 0);
  ' "$HOME/.timesaver/writer/install-change.json") >/dev/null 2>&1 || return 1
 fi
}
show_help() { help_words | shown_words; }
help_words() {
 cat <<'MTS_HOW_TO_START'
Type /mindyend at the end of a session to save it.
Use /mindysave to keep the words of a chat.
Use /mindyload to give your AI all the context it needs for any work you've saved.
Use /mindysearch to search for anything in your TimeSaver.
MTS_HOW_TO_START
 if help_setup_finished; then
  cat <<'MTS_HELP_CONTACT'
Use /mindyteam to send a bug report, give feedback or ask a question.
MTS_HELP_CONTACT
 else
  cat <<'MTS_HELP_CONTACT'
Open https://install.mindy.build/help to send a bug report, give feedback or ask a question.
MTS_HELP_CONTACT
 fi
 cat <<'MTS_HOW_TO'
Use /mindyhelp for a reminder of these instructions.

Here's what to do right now to immediately save time with your TimeSaver...

1. Choose at least three of your most important recent sessions where you had ideas and made decisions which you don't want to forget and you want a future AI to know.
2. Open one of these chats. If typing /mindyend there doesn’t show it in the list, sorry it’s missing. Please go to another chat and come back to this one. If it still doesn’t show, close the app completely and open it again.
3. Type /mindyend at the bottom of the chat.
4. MINDy will save every time you asked, decided or did something important to your TimeSaver.
5. When you want to pick up that project again, type /mindyload [subject] or /mindyload alone to select a saved session.
6. Repeat for as many chats and sessions that you want to keep! :)

(And use /mindysearch to find anything in your entire TimeSaver.)

Remember: MINDy TimeSaver gets more valuable the more you use it. So don't forget: When you want to save time by saving time, always /mindyend.
MTS_HOW_TO
}
read_content_root() {
 content_root="$HOME/timesaver"
 location_bun=${1:-$HOME/.timesaver/bin/bun}
 [ -x "$location_bun" ] && [ -d "$HOME/.timesaver" ] || return 0
 # During setup this read is a recorded step (see held), so a stop ends it at once.
 if [ -n "${tmp:-}" ]; then
  held "$location_bun" -e "$content_root_reader" "$HOME/.timesaver" >"$tmp/content-root" || return 1
  content_root=$(cat "$tmp/content-root")
 else
  content_root=$(cd "$HOME/.timesaver" && "$location_bun" -e "$content_root_reader" "$HOME/.timesaver")
 fi
 # Bun gives a Windows path (C:\Users\...). Everything below reads a folder as /c/Users/..., as $HOME is.
 if [ "${windows:-false}" = true ]; then content_root=$(cygpath -u "$content_root"); fi
}
content_root_reader='
   const root = process.argv[1];
   let path = ["install-state.json", "kept-saves.json"].map(name => root + "/" + name).find(path => require("node:fs").existsSync(path));
   if (!path && require("node:fs").existsSync(root + "/install-transaction.json")) {
    const tx = await Bun.file(root + "/install-transaction.json").json();
    const state = tx.changed?.find(item => item.destination === root + "/install-state.json");
    if (state?.backup?.startsWith(root + "/install-state.json.previous-") && !state.backup.slice(root.length + 1).includes("/")) path = state.backup;
   }
   const state = path ? await Bun.file(path).json() : {};
   process.stdout.write(typeof state.contentRoot === "string" ? state.contentRoot : process.env.HOME + "/timesaver");
'
# Installing replaces the saves folder as a whole: the installer moves it aside and puts the new one in its place. The
# ChatGPT app and the Codex app on "Ask for approval" let a command write only inside the folders it was granted, never
# move one of them, so a folder with a one-off name is made beside the saves folder and removed again first, before
# anything is asked of the server or changed. It exits 0 when that was allowed, 2 when the app refused it, 3 when
# something else did (setup then goes on as before) and 4 when the folder was made and could not be removed.
saves_parent_check='
 use Errno;
 my $parent = $ARGV[0];
 for (1 .. 10) {
  my $name = sprintf(".timesaver-setup-check-%d-%08x", $$, int(rand(4294967295)));
  if (mkdir("$parent/$name", 0700)) {
   exit 0 if rmdir("$parent/$name");
   print STDERR "made $name beside the saves folder for its check and could not remove it: $!\n";
   exit 4;
  }
  next if $!{EEXIST};
  my $why = "$!";
  if ($!{EPERM}) {
   # The privacy settings of the Mac refuse reading the folder too, where the app lets setup read. A locked folder
   # (the user and system lock and append-only marks, 0x60006) refuses a new folder in the same words.
   my $flags;
   if (open(my $look, "-|", "/usr/bin/stat", "-f", "%f", $parent)) { $flags = <$look>; close($look) or undef $flags; }
   if (opendir(my $listing, $parent) && defined $flags && $flags =~ /^[0-9]+\s*$/ && !($flags & 0x60006)) {
    print STDERR "the app refused a folder beside the saves folder: $why\n";
    exit 2;
   }
  }
  print STDERR "could not make a folder beside the saves folder for its check: $why\n";
  exit 3;
 }
 print STDERR "found a folder of the same name beside the saves folder ten times\n";
 exit 3;
'
# A removal that keeps the saves takes TimeSaver's own Bun away and leaves the record of where they are, which may be a
# folder the person chose. The Mac's Perl reads that place here, in the order content_root_reader has. It prints nothing
# when there is no record it can read, and the folder named timesaver in the home folder is then the one that counts.
kept_place_reader='
 use JSON::PP;
 for my $name ("install-state.json", "kept-saves.json") {
  open(my $file, "<", "$ARGV[0]/$name") or next;
  my $state = eval { local $/; JSON::PP->new->utf8->decode(<$file>) };
  my $place = ref($state) eq "HASH" ? $state->{contentRoot} : undef;
  if (defined $place && !ref($place)) { utf8::encode($place); print $place; }
  exit 0;
 }
'
# Only there, on a Mac: Claude, a PC and Codex in a terminal go on as before.
in_the_app() {
 [ "${windows:-false}" = false ] || return 1
 if started_from_claude; then return 1; fi
 case "$(host_ui)" in chatgpt-app|codex-app) return 0 ;; esac
 return 1
}
if [ "${1:-}" = "--host-ui" ]; then host_ui; printf '\n'; exit 0; fi
if [ "${1:-}" = "--setup-stage" ]; then
 if [ -f "$HOME/.timesaver/setup-progress.json" ] && [ -x "$HOME/.timesaver/bin/bun" ]; then
  (cd "$HOME/.timesaver" && "$HOME/.timesaver/bin/bun" -e 'process.stdout.write((await Bun.file(process.argv[1]).json()).stage)' "$HOME/.timesaver/setup-progress.json")
 fi
 exit 0
fi
if [ "${1:-}" = "--setup-complete" ]; then rm -f "$HOME/.timesaver/setup-progress.json"; exit 0; fi
if [ "${1:-}" = "--help" ] || [ "${1:-}" = "help" ]; then show_help; exit 0; fi
if [ "${1:-}" = "--folder-info" ]; then
 read_content_root
 printf '%s\n' "Your saves are $(folder_place). MINDy TimeSaver works with Claude or ChatGPT, with other AIs coming soon. They all read the same memories and build the same context, so you are not locked in to one company. This folder is yours, not any company's. You can move it anywhere, at any time, by asking me."
 exit 0
fi
# Do not let variables left by a retired installer reach child programs.
unset code chat_code_copy chat_pipe
account_plugin=false
chosen_action=
writer_mode=--prepare
while [ "$#" -gt 0 ]; do
 case "$1" in
  --writer-choice)
   shift
   case "${1:-}" in prepare) writer_mode=--writer-prepare ;; keep) writer_mode=--writer-keep ;; *) exit 1 ;; esac
   shift ;;
  --account-plugin) account_plugin=true; shift ;;
  --chosen-action)
   shift; chosen_action=${1:-}
   [ "$chosen_action" = update ] || { printf '%s\n' 'Type /install-mts to set up MINDy TimeSaver.' | shown_words; exit 1; }
   shift ;;
  *) printf '%s\n' 'Type /install-mts to set up MINDy TimeSaver.' | shown_words; exit 1 ;;
 esac
done

tmp=
finished=false
pending_report=
install_writes=false
timeout_rollback=false
last_tool_error=
step='starting MINDy TimeSaver setup'
cleanup() { [ -z "$tmp" ] || rm -rf "$tmp"; }
# A stop can arrive while a function's output goes to a temporary file, so the
# stop sentence uses the chat's own output, kept on descriptor 8.
exec 8>&1
# The stop record is kept on this computer first. The report to MINDY's install
# server goes only after the person has their reply (see send_report).
stop_setup() { trap '' HUP INT TERM; finished=true; report_stop "$1" || :; stop_steps; cleanup 1; printf '%s\n' "$1" | shown_words >&8; send_report; exit 1; }
on_signal() { stop_setup "Sorry, setup stopped while $step. $interrupted"; }
on_exit() { status=$?; stop_steps; if [ "$status" != 0 ] && [ "$finished" = false ]; then report_stop "Sorry, setup stopped while $step. $generic" || :; fi; cleanup "$status"; if [ "$status" != 0 ] && [ "$finished" = false ]; then printf '%s\n' "Sorry, setup stopped while $step. $generic" | shown_words >&8; send_report; fi; }
# Interruption is handled from here on.
trap on_signal HUP INT TERM

# Release checks also have a two-minute running limit.
release_check_seconds=120
held() {
 last_tool_error=
 held_limit=0
 held_activity=$step
 if [ "$1" = --release-check ]; then shift; held_limit=$release_check_seconds; held_activity='checking that the download comes from MINDy'; fi
 step_launch main "$held_activity" "$held_limit" "" "$tmp" "$@" || return 1
 step_wait main
 held_status=$step_status
 step_end main
 if [ -f "$step_files.timeout" ]; then step_timed_out "$held_activity" || return 1; fi
 remember_tool_error "$held_status" "$step_files.err" "$step_files.stdout"
 return "$held_status"
}

step_timed_out() { step_stopped "$1 took too long"; }

step_stopped() {
 [ "$timeout_rollback" = false ] || return 1
 stop_reason=$1
 stop_steps
 if [ "$install_writes" = false ]; then
  timeout_result='Nothing was installed.'
 else
  timeout_rollback=true
  # The installer can still be the only thing that has written files.
  if { [ -f "${state_root:-}/install-transaction.json" ] || [ -f "${state_root:-}/writer/install-change.json" ]; } &&
   { if command -v rollback_registration >/dev/null 2>&1; then rollback_registration
     else run_step "$bun" "$installer" "$release" "$content_root" "$state_root" --rollback >/dev/null 2>&1; fi; }; then
   timeout_result='Setup undid the changes to your TimeSaver files.'
  else
   timeout_result='Setup could not confirm that it restored your TimeSaver files.'
  fi
 fi
 stop_setup "Sorry, MINDy TimeSaver setup stopped because $stop_reason. $timeout_result $timeout_retry"
}

# Each step uses the same file-based startup: the supervisor records its
# process group, then setup gives it permission to run. No named pipes are
# opened, including for output. Only the background supervisor reads its
# anonymous pipes, using select so it can also check for a stop or dead parent.
group_grace=100
step_start_seconds=5
perl_program=/usr/bin/perl
perl_probe_pid=

stop_perl_probe() {
 [ -n "$perl_probe_pid" ] || return 0
 kill -KILL "$perl_probe_pid" 2>/dev/null || :
 wait "$perl_probe_pid" 2>/dev/null || :
 perl_probe_pid=
}

setup_perl_works() {
 [ -x "$perl_program" ] || return 1
 (
  unset PERL5OPT PERL5LIB PERLLIB
  # A successful exit alone could come from a launcher that never ran Perl.
  # Check that it ran our code and can use the clock the supervisor needs.
  exec "$perl_program" -e 'require Time::HiRes; Time::HiRes::clock_gettime(Time::HiRes::CLOCK_MONOTONIC()); exit 42;'
 ) </dev/null >/dev/null 2>&1 8>&- &
 perl_probe_pid=$!
 perl_probe_deadline=$((${SECONDS:-0} + step_start_seconds + 1))
 perl_probe_looks=0
 while kill -0 "$perl_probe_pid" 2>/dev/null; do
  if [ "${SECONDS:-0}" -ge "$perl_probe_deadline" ] || [ "$perl_probe_looks" -ge "$((step_start_seconds * 100))" ]; then
   stop_perl_probe
   return 1
  fi
  /bin/sleep 0.01
  perl_probe_looks=$((perl_probe_looks + 1))
 done
 perl_probe_status=0
 wait "$perl_probe_pid" 2>/dev/null || perl_probe_status=$?
 perl_probe_pid=
 [ "$perl_probe_status" = 42 ]
}

step_count=0
main_files= main_holder=
watch_files= watch_holder=
step_supervisor='
use strict;
use warnings;
# Only a timed or still-running step needs the high-resolution clock.
sub now {
 require Time::HiRes;
 return Time::HiRes::clock_gettime(Time::HiRes::CLOCK_MONOTONIC());
}

my ($owner, $files, $limit, $grace, $stall, $directory, @command) = @ARGV;
my $deadline = $limit ? now() + $limit : 0;
my $stopping = 0;
$SIG{$_} = sub { $stopping = 1 } for qw(HUP INT TERM);
$SIG{PIPE} = q(IGNORE);
# MSYS can keep the recorded parent number after the parent has been killed.
my $msys = $^O eq q(msys) || $^O eq q(cygwin);
sub owner_gone { getppid() != $owner || ($msys && !kill(0, $owner)) }
sub cancelled { $stopping || owner_gone() || -f "$files.cancel" }
sub record {
 my ($name, $value) = @_;
 open my $file, q(>:raw), "$files.$name" or return;
 my $written = print {$file} "$value\n";
 return close($file) && $written;
}
exit 1 if cancelled();
pipe(my $start_read, my $start_write) or die "step start pipe: $!";
pipe(my $state_read, my $state_write) or die "step status pipe: $!";
pipe(my $out_read, my $out_write) or die "step output pipe: $!";
pipe(my $err_read, my $err_write) or die "step error pipe: $!";
open my $out_copy, q(>:raw), "$files.stdout" or die "step output file: $!";
open my $err_copy, q(>:raw), "$files.err" or die "step error file: $!";
binmode STDOUT;
binmode STDERR;

my $group = fork();
die "step fork: $!" unless defined $group;
if ($group == 0) {
 close $start_write;
 close $state_read;
 close $out_read;
 close $err_read;
 $SIG{$_} = q(DEFAULT) for qw(HUP INT TERM PIPE);
 setpgrp(0, 0) or exit(1);
 syswrite($state_write, "ready\n") or exit(1);
 my $start;
 sysread($start_read, $start, 1) && $start eq q(1) or exit(1);
 close $start_read;
 open STDIN, q(<), q(/dev/null) or exit(1);
 open STDOUT, q(>&), $out_write or exit(1);
 open STDERR, q(>&), $err_write or exit(1);
 close $out_write;
 close $err_write;
 chdir $directory or exit(1);
 my $result = system { $command[0] } @command;
 my $status = $result < 0 ? 127 : $result & 127 ? 128 + ($result & 127) : $result >> 8;
 syswrite($state_write, "$status\n");
 exit($status);
}

close $start_read;
close $state_write;
close $out_write;
close $err_write;
# Perl select takes a bit mask of file descriptors. The pipes below it each
# have just one reader, so a ready descriptor can be read without blocking.
my %streams = map { fileno($_) => $_ } ($state_read, $out_read, $err_read);
my $readable = q();
vec($readable, $_, 1) = 1 for keys %streams;
my $state_fd = fileno($state_read);
my %output = (fileno($out_read) => [$out_copy, \*STDOUT], fileno($err_read) => [$err_copy, \*STDERR]);
my ($ready, $started, $status, $state) = (0, 0, undef, q());
my $state_open = 1;
sub collect {
 my ($wait) = @_;
 my $available = $readable;
 return 0 unless select($available, undef, undef, $wait) > 0;
 for my $fd (keys %streams) {
  next unless vec($available, $fd, 1);
  my $input = $streams{$fd};
  my $count = sysread($input, my $data, 65536);
  next unless defined $count;
  if (!$count) {
   $state_open = 0 if $fd == $state_fd;
   delete $streams{$fd};
   vec($readable, $fd, 1) = 0;
   close $input;
   next;
  }
  if ($fd == $state_fd) {
   $state .= $data;
   while ($state =~ s/\A([^\n]*)\n//) {
    my $message = $1;
    if ($message eq q(ready)) { $ready = 1; record(q(group), $group) or $stopping = 1; }
    elsif ($message =~ /\A[0-9]+\z/) { $status = 0 + $message; }
   }
  } else {
   my ($copy, $stream) = @{$output{$fd}};
   print {$copy} $data;
   # The copy is kept even if the app has closed its output.
   while (length $data) {
    my $written = syswrite($stream, $data);
    last unless $written;
    substr($data, 0, $written, q());
   }
  }
 }
 return 1;
}
while (!defined($status) && $state_open && !cancelled()) {
 if ($deadline && now() >= $deadline) {
  record(q(timeout), q(release));
  last;
 }
 last if length($stall) && -f $stall;
 if ($ready && !$started && -f "$files.start") {
  $started = syswrite($start_write, q(1)) || 0;
  close $start_write;
  last unless $started;
 }
 collect($ready && !$started ? 0.002 : 0.05);
}
close $start_write unless $started;

# Keep the group leader uncollected until the final signal. Its group number
# cannot be reused in the meantime. A command that leaves its group is outside
# this cleanup, as before. On Linux, an uncollected zombie alone counts for
# kill(0), so ignore zombies when deciding whether there is more to stop.
sub group_left {
 return 0 unless kill 0, -$group;
 return 1 unless $^O eq q(linux);
 for my $path (glob(q(/proc/[0-9]*/stat))) {
  my $stat;
  if (!open($stat, q(<), $path)) { return 1 if -e $path; next; }
  my $line = <$stat>;
  return 1 if defined($line) && $line =~ /\) [^ZX] \d+ $group /;
 }
 return 0;
}
if ($ready) {
 if (group_left()) {
  kill q(TERM), -$group;
  kill q(CONT), -$group;
  # Short commands normally close the status pipe as they exit.
  collect(0.002) if %streams;
  if (group_left()) {
   # A killed setup cannot do any more work. End its group immediately.
   my $until = now() + (owner_gone() ? 0 : $grace * 0.05);
   while (group_left()) {
    if (now() >= $until) { kill q(KILL), -$group; last; }
    if (%streams) { collect(0.005); }
    else { select undef, undef, undef, 0.005; }
   }
  }
 }
} else {
 # No permission to start was sent. The child owns no command in this case.
 kill q(KILL), $group;
}
waitpid($group, 0);
# Drain bytes already written, without waiting for an escaped writer to close.
if (%streams && collect(0) && %streams) {
 my $drain_until = now() + 1;
 while (%streams && now() < $drain_until && collect(0)) {}
}
close $out_copy;
close $err_copy;
exit(defined($status) ? $status : 1);
'

step_open() {
 step_count=$((step_count + 1)); step_files="$tmp/step-$step_count"
 eval "${1}_files=\$step_files ${1}_holder="
 step_start_deadline=$((${SECONDS:-0} + step_start_seconds + 1))
}
step_exec() {
 step_limit=$1; step_stall=$2; shift 2
 unset PERL5OPT PERL5LIB PERLLIB
 exec "$perl_program" -e "$step_supervisor" -- "$$" "$step_files" "$step_limit" "$group_grace" "$step_stall" "$@" 8>&- 9>&-
}
step_launch() {
 launch_slot=$1; launch_activity=$2; shift 2
 step_open "$launch_slot"
 step_exec "$@" &
 launch_status=0
 step_started "$launch_slot" || launch_status=$?
 case "$launch_status" in
  0) return 0 ;;
  124) step_timed_out "$launch_activity" || step_cancel "$launch_slot" ;;
  *) step_stopped "it couldn’t start ${launch_activity#starting }" || step_cancel "$launch_slot" ;;
 esac
 return 1
}
step_started() {
 eval "${1}_holder=\$!"
 step_start_looks=0
 while ! step_group "$step_files"; do
  if [ "${SECONDS:-0}" -ge "$step_start_deadline" ] || [ "$step_start_looks" -ge "$((step_start_seconds * 334))" ]; then
   return 124
  fi
  kill -0 "$!" 2>/dev/null || return 1
  # The Mac ships bash 3, whose read builtin has no fractional timeout.
  /bin/sleep 0.003
  step_start_looks=$((step_start_looks + 1))
 done
 : >"$step_files.start"
}
step_group() {
 step_g=
 if [ -f "$1.group" ]; then IFS= read -r step_g <"$1.group" || step_g=; fi
 case "$step_g" in ''|0|*[!0-9]*) return 1 ;; *) return 0 ;; esac
}
step_wait() {
 eval "step_holder_pid=\$${1}_holder step_files=\$${1}_files"
 step_status=0
 wait "$step_holder_pid" || step_status=$?
}
step_end() {
 eval "step_files=\$${1}_files ${1}_files= ${1}_holder="
}
step_cancel() {
 eval "step_files=\$${1}_files step_holder_pid=\$${1}_holder"
 [ -n "$step_files" ] && [ -n "$step_holder_pid" ] || return 0
 : >"$step_files.cancel"
 if [ ! -f "$step_files.start" ]; then
  # A starter can hang before it reaches the supervisor. No permission to
  # start was given, and closing its anonymous pipe rules out a late start.
  kill -KILL "$step_holder_pid" 2>/dev/null || :
 fi
 wait "$step_holder_pid" 2>/dev/null || :
 step_end "$1"
}
# Stop the watch first. It can no longer flag a completed transfer.
stop_steps() {
 stop_perl_probe
 step_cancel watch
 step_cancel main
}

# The runner. It runs a command, in the step's group, and watches whether that
# command is still making progress. Stopping, and ending what the command left
# in the group when it finishes, are done by the step (see Steps above).
# git started by the command does no housekeeping of its own (automatic gc and
# maintenance), the usual way git leaves a process running after the command
# has finished.
# In watch mode the runner stops a command only after 2 minutes in which its own
# processes, read from macOS's own process records, showed no progress at all:
# none used processor time, and none started or ended. Reading the records
# directly needs no other program, so it also works where a sandbox refuses
# ps. The clock runs only while the records can be read and show the command,
# so a command setup cannot see is never stopped for taking long. A working
# command shows progress within seconds, and 2 minutes is longer than macOS
# waits for an unanswered connection (75 seconds), so a slow network is left to
# finish.
owner_runner='
 const { spawn } = require("node:child_process");
 const fs = require("node:fs");
 const [directory, stalledMarker, mode, command, ...args] = process.argv.slice(1);
 const stallMs = 120000, lookMs = 5000, followMs = 50;
 const system = (() => {
  try {
   const { dlopen, FFIType: T, ptr } = require("bun:ffi");
   const lib = dlopen("/usr/lib/libSystem.B.dylib", {
    proc_listpids: { args: [T.u32, T.u32, T.ptr, T.i32], returns: T.i32 },
    proc_pidinfo: { args: [T.i32, T.i32, T.u64, T.ptr, T.i32], returns: T.i32 },
   }).symbols;
   const ids = new Int32Array(65536);
   const bsd = new Uint8Array(136), bsdView = new DataView(bsd.buffer), task = new Uint8Array(96), taskView = new DataView(task.buffer);
   const list = (kind, value) => { const bytes = lib.proc_listpids(kind, value, ptr(ids), ids.byteLength); return bytes < 0 ? null : [...ids.subarray(0, bytes / 4)].filter(id => id > 0); };
   // A record that cannot be read is of a process that has gone only when macOS says no such process exists.
   const unread = pid => { try { process.kill(pid, 0); } catch (error) { if (error.code === "ESRCH") return "gone"; } return null; };
   return {
    // The processes in a process group, and the children of a process.
    inGroup: group => list(2, group),
    children: parent => list(6, parent),
    // Who a process is: its parent, group and start time. "gone" once it has ended or is a zombie; null while its record cannot be read.
    record: pid => lib.proc_pidinfo(pid, 3, 0n, ptr(bsd), 136) === 136 ? (bsdView.getUint32(4, true) === 5 ? "gone" : { parent: bsdView.getUint32(16, true), group: bsdView.getUint32(100, true), start: bsdView.getBigUint64(120, true) * 1000000n + bsdView.getBigUint64(128, true) }) : unread(pid),
    // The processor time a process has used; null when it cannot be read.
    cpu: pid => lib.proc_pidinfo(pid, 4, 0n, ptr(task), 96) === 96 ? taskView.getBigUint64(16, true) + taskView.getBigUint64(24, true) : null,
   };
  } catch { return null; }
 })();
 // The processes whose progress counts. A process is known by its number and
 // start time, because macOS gives a number that is free to another program.
 // Only a process confirmed to be the command or one it started is held:
 //  - the command itself (taken while it has not yet been collected, so its
 //    number can belong to no other program);
 //  - a child of a held process, listed while that process is confirmed, before
 //    and after the listing, to be the same one, and itself showing that parent;
 //  - a process in the group of the step itself, every process of which
 //    belongs to setup;
 //  - a process in a group a held process made (the number of the group is the
 //    number of that process), listed while that process is confirmed, before
 //    and after the listing, to be the same one.
 // A held process is let go only once it is confirmed gone: ended, or its number
 // now belongs to a process that started at another time. While its record
 // cannot be read it is kept, and every look is unavailable.
 const holder = (system, self, stepGroup) => {
  const held = new Map();
  const known = record => record !== null && record !== "gone";
  const confirmed = (pid, start) => { const record = system.record(pid); return known(record) && record.start === start ? record : null; };
  const take = pid => { if (held.has(pid)) return; const record = system.record(pid); if (known(record)) held.set(pid, record.start); };
  const follow = () => {
   const seen = new Map();
   for (const [pid, start] of held) {
    const record = system.record(pid);
    if (record === "gone" || (known(record) && record.start !== start)) held.delete(pid);
    else if (known(record)) seen.set(pid, record);
   }
   for (let grown = true; grown;) {
    grown = false;
    const found = [], groups = new Map([[stepGroup, null]]);
    for (const [parent, record] of seen) {
     const kids = system.children(parent) ?? [], candidates = [];
     for (const kid of kids) {
      if (kid === self || held.has(kid)) continue;
      const kidRecord = system.record(kid);
      if (known(kidRecord) && kidRecord.parent === parent && kidRecord.start >= record.start) candidates.push([kid, kidRecord]);
     }
     if (candidates.length && confirmed(parent, record.start)) found.push(...candidates);
     if (record.group === parent && parent !== stepGroup) groups.set(parent, record.start);
    }
    for (const [group, leaderStart] of groups) {
     const inside = system.inGroup(group) ?? [], candidates = [];
     for (const pid of inside) {
      if (pid === self || held.has(pid)) continue;
      const record = system.record(pid);
      if (known(record) && record.group === group) candidates.push([pid, record]);
     }
     if (candidates.length && (leaderStart === null || confirmed(group, leaderStart)?.group === group)) found.push(...candidates);
    }
    for (const [pid, record] of found) if (!held.has(pid)) { held.set(pid, record.start); seen.set(pid, record); grown = true; }
   }
  };
  // What the held processes have done so far, or null when that cannot be
  // seen: no process is held, or a held process cannot be confirmed to be the
  // same one, even if its processor time can be read.
  const observe = () => {
   follow();
   if (!held.size) return null;
   const parts = [];
   for (const [pid, start] of held) {
    if (!confirmed(pid, start)) return null;
    const time = system.cpu(pid);
    if (time === null || !confirmed(pid, start)) return null;
    parts.push(pid + ":" + time);
   }
   return parts.sort().join(",");
  };
  return { held, take, follow, observe };
 };
 const stepGroup = system?.record(process.pid)?.group;
 const tracked = system && typeof stepGroup === "number" ? holder(system, process.pid, stepGroup) : null;
 const env = { ...process.env };
 const count = /^[0-9]+$/.test(env.GIT_CONFIG_COUNT ?? "") ? Number(env.GIT_CONFIG_COUNT) : 0;
 [["gc.auto", "0"], ["maintenance.auto", "false"]].forEach(([key, value], index) => { env["GIT_CONFIG_KEY_" + (count + index)] = key; env["GIT_CONFIG_VALUE_" + (count + index)] = value; });
 env.GIT_CONFIG_COUNT = String(count + 2);
 const child = spawn(command, args, { cwd: directory, env, stdio: "inherit" });
 child.on("error", error => { process.stderr.write(JSON.stringify({ diagnostic: String(error.message).split(/[\r\n]/, 1)[0] }) + "\n"); process.exit(1); });
 // Until the command has been collected, its number can belong to no other program.
 const follow = () => { if (!tracked || !child.pid) return; if (child.exitCode === null && child.signalCode === null) tracked.take(child.pid); tracked.follow(); };
 follow();
 setInterval(follow, followMs);
 // The no-progress clock runs only between two looks that both saw the command.
 let seen = null, still = 0, lookedAt = 0;
 if (mode === "watch") setInterval(() => {
  const now = Date.now(), view = tracked ? tracked.observe() : null;
  if (view === null) { lookedAt = 0; return; }
  if (view !== seen) { seen = view; still = 0; } else if (lookedAt) still += now - lookedAt;
  lookedAt = now;
  if (still >= stallMs) { fs.writeFileSync(stalledMarker, "no progress\n"); process.exit(124); }
 }, lookMs);
 // A question an app answers at once, asked where its progress cannot be seen: no answer in the same time is a stall. The
 // command is ended here, because on a PC it is outside the group that the step ends.
 if (mode === "answer") setTimeout(() => { fs.writeFileSync(stalledMarker, "no answer\n"); child.kill("SIGKILL"); process.exit(124); }, stallMs);
 child.on("exit", status => process.exit(status ?? 1));
'
# Usage: run_owned <folder> <watch|answer|hold> <activity> <command...>.
run_owned() {
 owned_directory=$1; owned_mode=$2; owned_activity=$3; shift 3
 rm -f "$tmp/app-stalled"
 last_tool_error=
 step_launch main "$owned_activity" 0 "" "$tmp" "$bun" -e "$owner_runner" "$owned_directory" "$tmp/app-stalled" "$owned_mode" "$@" || return 1
 step_wait main; owned_status=$step_status
 step_end main
 remember_tool_error "$owned_status" "$step_files.err" "$step_files.stdout"
 return "$owned_status"
}
# An app's plugin command, watched for progress, or given a time to answer in.
app_watch=watch
run_app_in() { app_directory=$1; shift; run_owned "$app_directory" "$app_watch" "$step" "$@"; }
run_app() { run_app_in "$tmp" "$@"; }
# A step of setup's own that may start processes of its own.
run_step() { run_owned "$tmp" hold "$step" "$@"; }

gate_curl() { exec "${curl_program:-/usr/bin/curl}" "$@"; }

# A server transfer is never stopped for taking long. It is stopped only when
# not one byte has arrived for 2 minutes, which covers a connection that never
# gets set up as well as a transfer that stops. 2 minutes is longer than macOS
# waits for an unanswered connection (75 seconds), so a slow network is left to
# finish. The watch marks a stalled transfer. Only its own supervisor signals
# the transfer's group, whose number it still owns.
transfer_stall_seconds=120
transfer_watch='output=$1 limit=$2 marker=$3 watched_size=-1 still=0
while :; do
 size=$(wc -c <"$output" 2>/dev/null) || size=0
 size=$((size + 0))
 if [ "$size" != "$watched_size" ]; then watched_size=$size; still=0; else still=$((still + 1)); fi
 if [ "$still" -ge "$limit" ]; then : >"$marker"; exit 0; fi
 /bin/sleep 1
done'
# Usage: gate_transfer <output file> <curl arguments>. curl's -w output is left in "$tmp/transfer-status".
gate_transfer() {
 last_tool_error=
 transfer_output=$1; shift
 rm -f "$tmp/transfer-stalled"; : >"$transfer_output"
 # --no-buffer: curl otherwise holds received bytes in its write buffer until
 # it is full or the transfer ends (curl 8.7.1, as macOS ships it), so a slow
 # transfer could look as if no byte had arrived.
 step_launch main 'starting the download' 0 "$tmp/transfer-stalled" "$tmp" "${curl_program:-/usr/bin/curl}" --no-buffer -o "$transfer_output" "$@" >"$tmp/transfer-status" 2>/dev/null || return 1
 if ! step_launch watch 'starting the check that the download keeps arriving' 0 "" "$tmp" /bin/bash --posix -p -c "$transfer_watch" timesaver-watch "$transfer_output" "$transfer_stall_seconds" "$tmp/transfer-stalled" >/dev/null 2>&1; then
  step_cancel main; return 1
 fi
 step_wait main; transfer_status=$step_status
 step_cancel watch
 step_end main
 remember_tool_error "$transfer_status" "$step_files.err" "$step_files.stdout"
 # curl's own code for a transfer that timed out.
 [ ! -f "$tmp/transfer-stalled" ] || transfer_status=28
 return "$transfer_status"
}

ensure_install_number() {
 install_number_file="$home/.timesaver/install-number"
 [ ! -L "$home/.timesaver" ] || return 1
 mkdir -p "$home/.timesaver" 2>"$tmp/install-number.err" || { remember_tool_error "$?" "$tmp/install-number.err"; return 1; }
 if [ -e "$install_number_file" ] || [ -L "$install_number_file" ]; then
  [ -f "$install_number_file" ] && [ ! -L "$install_number_file" ] && [ -O "$install_number_file" ] || return 1
  number_bytes=$(wc -c <"$install_number_file" | tr -d ' ')
  install_number=$(cat "$install_number_file")
  case "$install_number" in *[!0-9a-f]*) return 1 ;; esac
  if [ "$number_bytes" = 32 ] && [ "${#install_number}" = 32 ]; then return 0; fi
  [ "$number_bytes" -lt 32 ] && [ "$number_bytes" = "${#install_number}" ] || return 1
  # A prefix from an older interrupted write was never a complete identity.
  # Defer its repair to the verified release, so even an older installed helper
  # cannot refuse this retry before recovery. Stop reports stay silent meanwhile.
  return 2
 else
  fresh_number=$(/usr/bin/openssl rand -hex 16 2>"$tmp/install-number.err") || { remember_tool_error "$?" "$tmp/install-number.err"; return 1; }
  number_temporary=$(/usr/bin/mktemp "$home/.timesaver/.install-number.XXXXXX" 2>"$tmp/install-number.err") || { remember_tool_error "$?" "$tmp/install-number.err"; return 1; }
  printf '%s' "$fresh_number" >"$number_temporary"
  ln "$number_temporary" "$install_number_file" 2>"$tmp/install-number.err" || remember_tool_error "$?" "$tmp/install-number.err"
  rm -f "$number_temporary"
 fi
 [ -f "$install_number_file" ] && [ ! -L "$install_number_file" ] && [ -O "$install_number_file" ] || return 1
 [ "$(wc -c <"$install_number_file" | tr -d ' ')" = 32 ] || return 1
 install_number=$(cat "$install_number_file")
 case "$install_number" in *[!0-9a-f]*|'') return 1 ;; esac
 [ "${#install_number}" = 32 ]
}

# Diagnostic only. The person's fixed reply never includes tool output.
remember_tool_error() {
 [ "$1" = 0 ] && return 0
 [ -z "$last_tool_error" ] || return 0
 tool_status=$1; shift
 tool_line=$(LC_ALL=C cat "$@" 2>/dev/null; printf ' .')
 tool_line=${tool_line% .}
 last_tool_error=$(clean_tool_reason "$tool_line")
 [ -n "$last_tool_error" ] || last_tool_error="command exited with status $tool_status"
}
clean_tool_reason() {
 printf '%s' "$1" | LC_ALL=C awk '
 function remove_literal(text, secret, position, out) {
  if (length(secret) < 8) return text;
  out = "";
  while ((position = index(text, secret)) > 0) { out = out substr(text, 1, position - 1) "[redacted]"; text = substr(text, position + length(secret)); }
  return out text;
 }
 { body = body $0 "\n" }
 END {
  for (name in ENVIRON) if (toupper(name) ~ /TOKEN|SECRET|KEY|PASSWORD|CREDENTIAL|MEMBERSHIP|ACCESS.?CODE/) secrets[++count] = ENVIRON[name];
  for (i = 1; i <= count; i++) for (j = i + 1; j <= count; j++) if (length(secrets[j]) > length(secrets[i])) { swap = secrets[i]; secrets[i] = secrets[j]; secrets[j] = swap; }
  for (i = 1; i <= count; i++) body = remove_literal(body, secrets[i]);
  printf "%s", body;
 }
 ' | LC_ALL=C awk '
 function diagnostic_text(line, i, char, out) {
  sub(/^[[:space:]]*\{"diagnostic":[[:space:]]*"/, "", line);
  sub(/"\}[[:space:]]*$/, "", line);
  out = "";
  for (i = 1; i <= length(line); i++) {
   char = substr(line, i, 1);
   if (char == "\\") {
    char = substr(line, ++i, 1);
    if (char ~ /^[nr]$/) break;
    if (char ~ /^[tbf]$/) char = " ";
   }
   out = out char;
  }
  return out;
 }
 /^[[:space:]]*\{"diagnostic":[[:space:]]*"([^"\\]|\\.)*"\}[[:space:]]*$/ { if (!diagnostic) diagnostic = diagnostic_text($0); next }
 /^[[:space:]]*$/ { next }
 /^[[:space:]]*[0-9]+[[:space:]]*\|/ { next }
 /^[[:space:]]*\^[[:space:]]*$/ { next }
 /^[[:space:]]*[=*#~_-][=*#~_-][=*#~_-]+[[:space:]]*$/ { next }
 { if (!first) first = $0 }
 END { if (first) print first; if (diagnostic && diagnostic != first) print diagnostic }
 ' | LC_ALL=C tr -d '\000-\011\013-\037\177' | sed -E \
  -e 's/(Bearer|Basic)[[:space:]]+[^[:space:]]+/\1 [redacted]/g' \
  -e 's/([Tt][Oo][Kk][Ee][Nn]|[Ss][Ee][Cc][Rr][Ee][Tt]|[Pp][Aa][Ss][Ss][Ww][Oo][Rr][Dd]|[Cc][Rr][Ee][Dd][Ee][Nn][Tt][Ii][Aa][Ll]|[Aa][Pp][Ii][_-]?[Kk][Ee][Yy]|[Aa][Cc][Cc][Ee][Ss][Ss][_-]?[Cc][Oo][Dd][Ee])[[:space:]]*[:=][[:space:]]*[^ ,;]+/\1=[redacted]/g' \
  -e 's/[A-Za-z0-9-]{3,32}\.[A-Za-z0-9_-]{40,}/[code removed]/g' | LC_ALL=C awk '
 function path_start(line, i) {
  for (i = 1; i <= length(line); i++) {
   if (i > 1 && substr(line, i - 1, 1) ~ /[[:alnum:]_.-]/) continue;
   if (substr(line, i, 3) ~ /^([\\\/]|~\/|[[:alpha:]]:[\\\/])/) return i;
  }
  return 0;
 }
 function redact_paths(line, start, separator, redacted) {
  while ((start = path_start(line))) {
   redacted = redacted substr(line, 1, start - 1) "[path]";
   # Folder names can contain punctuation and spaces. Use the last cause separator.
   for (separator = length(line) - 1; separator > start; separator--) {
    if (substr(line, separator, 2) == ": ") break;
   }
   if (separator <= start) return redacted;
   redacted = redacted ": ";
   line = substr(line, separator + 2);
  }
  return redacted line;
 }
 { line = substr(redact_paths($0), 1, 400); if (!reason) reason = line; else if (index(line, reason ": ") == 1) reason = line; else if (!index(reason, line)) reason = reason ": " line }
 END { printf "%s", reason }
 ' | head -c 400
}
json_text() { printf '%s' "$1" | LC_ALL=C tr -d '\000-\010\013-\037\177' | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e "s/$(printf '\t')/\\\\t/g"; }
# The person's /timesaver-reports-off setting. No reports.json means reports are on. Only the exact
# setting /timesaver-reports-on writes keeps them on; off, or anything else found there, keeps them off.
reports_off() {
 reports_setting="$home/.timesaver/reports.json"
 if [ ! -e "$reports_setting" ] && [ ! -h "$reports_setting" ]; then return 1; fi
 if [ -h "$reports_setting" ]; then return 0; fi
 if [ ! -f "$reports_setting" ]; then return 0; fi
 if [ "$(LC_ALL=C tr -d ' \t\r\n' 2>/dev/null <"$reports_setting")" = '{"off":false}' ]; then return 1; fi
 return 0
}
# Bug reports a person switched off stay off through a removal, Keep or Delete, and an install or update that finds
# them off says so once (Mike's decisions 2a and 3a, Events 4892130 and 4892174). Only the exact setting
# /timesaver-reports-off writes is told back as their own choice; anything else is left to reports_off above.
reports_still_off='Bug reports are still off, as you set them before. To send them again, type /timesaver-reports-on.'
reports_set_off() {
 reports_setting="$home/.timesaver/reports.json"
 if [ -h "$reports_setting" ]; then return 1; fi
 if [ ! -f "$reports_setting" ]; then return 1; fi
 [ "$(LC_ALL=C tr -d ' \t\r\n' 2>/dev/null <"$reports_setting")" = '{"off":true}' ]
}
report_stop() {
 diagnostic_reason=$1
 [ -z "$last_tool_error" ] || diagnostic_reason="$diagnostic_reason: $(clean_tool_reason "$last_tool_error")"
 [ -z "${registration_rollback_error:-}" ] || diagnostic_reason="$diagnostic_reason; rollback also failed: $(clean_tool_reason "$registration_rollback_error")"
	[ -n "${home:-}" ] || return 0
	stamp=$(date -u +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || printf 'unknown-time')
	report_id="$(printf '%s' "$stamp" | tr ':' '-')-$$"
	stop_root="$home/.timesaver/setup-stops"
	note="$stop_root/$report_id.txt"
	if mkdir -p "$stop_root" 2>/dev/null; then
		chmod 700 "$home/.timesaver" "$stop_root" 2>/dev/null || :
		printf 'MINDy TimeSaver setup stop\nTime (UTC): %s\nStep: %s\nReason: %s\n' "$stamp" "$step" "$diagnostic_reason" >"$note" 2>/dev/null || :
		chmod 600 "$note" 2>/dev/null || :
	fi
	# The note above stays on this computer. Nothing is sent while reports are off.
	if reports_off; then return 0; fi
	ensure_install_number || return 0
	app='not known'
	if [ -n "${CLAUDECODE:-}${CLAUDE_CODE_SESSION_ID:-}" ]; then app='Claude Code'
	elif [ -n "${CODEX_THREAD_ID:-}${CODEX_SESSION_ID:-}${CODEX_CLI_PATH:-}" ]; then app=Codex; fi
	report=$(printf '{"report":"mts-setup-stop/v1","reportId":"%s","installNumber":"%s","step":"%s","reason":"%s","stopNote":"","app":"%s","mindyVersion":"%s","macosVersion":"%s","stoppedAt":"%s"}' "$(json_text "$report_id")" "$install_number" "$(json_text "$step")" "$(json_text "$diagnostic_reason")" "$app" "$(json_text "${installed_version:-}")" "$(json_text "$(/usr/bin/sw_vers -productVersion 2>/dev/null || :)")" "$(json_text "$stamp")")
	pending_report=$report
	return 0
}
# The report goes to MINDY's install server only after the person has their
# reply, and on its own, so a slow or unreachable server never holds the reply
# up. It ends within 15 seconds (curl's own limits) and touches nothing else.
send_report() {
	[ -n "$pending_report" ] || return 0
	(
	 trap '' HUP INT TERM
	 gate_curl -sS --connect-timeout 5 --max-time 10 -H 'Content-Type: application/json' --data-binary @- 'https://gate.mindy.build/mts/setup-stops' <<MTS_STOP_REPORT
$pending_report
MTS_STOP_REPORT
	) >/dev/null 2>&1 8>&- &
	pending_report=
}
# The stop is kept and reported as written. Only the line the person reads shows the app's commands.
fail_as() { finished=true; reason="Sorry, setup stopped while $step. $1"; report_stop "$reason" || :; printf '%s\n' "$reason" | shown_words; send_report; exit 1; }
# 28 means not one byte arrived for 2 minutes (see gate_transfer).
fail_transfer() { if [ "$1" = 28 ]; then fail_as "$stalled_transfer"; fi; fail_as "$unreachable"; }

# A setup stop report would itself write installation data and contact the gate.
if ! setup_perl_works; then
 printf '%s\n' 'Sorry, MINDy TimeSaver setup stopped because it couldn’t run Perl, a program it needs. Nothing was installed or changed. Please get help at https://install.mindy.build/help.'
 exit 1
fi

installed_version=
if [ -f "$HOME/.timesaver/install-state.json" ] && [ ! -f "$HOME/.timesaver/install-transaction.json" ]; then
  installed_version=$(sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$HOME/.timesaver/install-state.json" | head -n 1)
 fi
repairing=false
writer_setup_pending=false
writer_first_install=false
writer_setup_version=
trap on_exit EXIT

[ -n "$tmp" ] || tmp=$(mktemp -d 2>&1) || { last_tool_error=$tmp; tmp=; fail_as "$generic"; }
plugin_root=$({ CDPATH= cd -- "$(dirname "$0")/.." && pwd -P; } 2>"$tmp/plugin-root.err") || { remember_tool_error "$?" "$tmp/plugin-root.err"; fail_as "$generic"; }
home=${HOME:-}
[ -n "$home" ] || fail_as "$generic"
step='checking this computer can run MINDy TimeSaver'
[ "$(uname -s)" = Darwin ] || [ "${windows:-false}" = true ] || fail_as 'Setup needs to run on this computer. Click the </> button, choose Local (older versions say This computer) and run /install-mts there.'
if [ "${windows:-false}" = true ]; then
 # Git for Windows has no /usr/bin/curl and no shasum. Use the one Windows ships, by its fixed place and not through the
 # PATH, and a shasum that calls Git's own sha256sum and sha512sum, so every check below is the same check.
 curl_real="$(cygpath -u "${SYSTEMROOT:-C:\\Windows}")/System32/curl.exe"
 [ -x "$curl_real" ] || fail_as "$generic"
 mkdir -p "$tmp/windows-tools"
 # A finish script left by an earlier removal is not wanted by a new install.
 rm -f "$HOME"/.timesaver-finish.ps1 "$HOME"/.timesaver-finish-*.ps1 2>/dev/null || :
 # Windows' curl fails a connection when it cannot reach the certificate revocation server (some office networks block it).
 # With this it still checks revocation when the server answers.
 # An older curl.exe does not know that option and stops at once (exit 2, before any request): the same request is then made without it.
 printf '%s\n' '#!/bin/sh' "\"$curl_real\" --ssl-revoke-best-effort \"\$@\"; status=\$?" '[ "$status" = 2 ] || exit "$status"' "exec \"$curl_real\" \"\$@\"" >"$tmp/windows-tools/fetch"
 chmod 700 "$tmp/windows-tools/fetch"
 curl_program="$tmp/windows-tools/fetch"
 printf '%s\n' '#!/bin/sh' '[ "$1" = -a ] || exit 2' 'exec "/usr/bin/sha$2sum" "$3"' >"$tmp/windows-tools/shasum"
 # The archive's listing is read in the form Windows' own tar prints, which is the Mac's form (Git's GNU tar lists differently).
 printf '%s\n' '#!/bin/sh' "exec \"$(cygpath -u "${SYSTEMROOT:-C:\\Windows}")/System32/tar.exe\" \"\$@\"" >"$tmp/windows-tools/tar"
 chmod 700 "$tmp/windows-tools/shasum" "$tmp/windows-tools/tar"
 PATH="$tmp/windows-tools:$PATH"; export PATH
fi
step='finding your saves folder'
read_content_root || fail_as "$generic"
if [ -x "$home/.timesaver/bin/bun" ] && [ ! -f "$home/.timesaver/install-transaction.json" ] && { [ -f "$home/.timesaver/install-state.json" ] || [ -f "$home/.timesaver/kept-saves.json" ]; }; then
 [ -d "$content_root" ] || fail_as "MINDy TimeSaver cannot reach your saves folder $(folder_place). Reconnect its disk or cloud folder, then try again. Your existing saves have not been changed."
fi
# See saves_parent_check. The app's refusal ends setup here with no stop note or report: either would write in
# .timesaver or ask a server, and the person's own setting is the cause. Anything else goes on as before, apart from a
# folder that was made and could not be removed, which stops with setup's ordinary words and a report saying so.
if in_the_app; then
 saves_now=$content_root
 if [ ! -x "$home/.timesaver/bin/bun" ]; then
  held "$perl_program" -e "$kept_place_reader" "$home/.timesaver" >"$tmp/kept-place" 2>/dev/null || last_tool_error=
  [ ! -s "$tmp/kept-place" ] || saves_now=$(cat "$tmp/kept-place")
 fi
 if [ -d "$saves_now" ]; then
  check_status=0
  held "$perl_program" -e "$saves_parent_check" "$(dirname "$saves_now")" >/dev/null 2>&1 || check_status=$?
  case "$check_status" in
   0) ;;
   2) finished=true; printf '%s\n' "$ask_for_approval" | shown_words; exit 1 ;;
   4) fail_as "$generic" ;;
   *) last_tool_error= ;;
  esac
 fi
fi
state_root="$home/.timesaver"
# A writer approval pause has installation state, but its original setup is
# still unfinished. Keep the journal's release and first-install identity.
if [ -f "$state_root/writer/install-change.json" ] && [ -x "$state_root/bin/bun" ]; then
 held "$state_root/bin/bun" -e '
  const change = await Bun.file(process.argv[1]).json();
  if (change.setupPending === true) {
   console.log(change.previous.product ? "update" : "install");
   console.log(change.next.version);
  }
 ' "$state_root/writer/install-change.json" >"$tmp/writer-setup" || fail_as "$generic"
 if [ -s "$tmp/writer-setup" ]; then
  writer_setup_pending=true
  [ "$(sed -n '1p' "$tmp/writer-setup")" != install ] || writer_first_install=true
  writer_setup_version=$(sed -n '2p' "$tmp/writer-setup")
 fi
fi
# The ordinary command repairs a finished signed release. A pending first
# install instead continues to the welcome and chat-keeping steps.
if [ "$chosen_action" != update ] && [ "$writer_first_install" = false ] && [ -f "$state_root/install-state.json" ] && [ ! -f "$state_root/install-transaction.json" ]; then repairing=true; fi
ensure_install_number || { number_status=$?; [ "$number_status" = 2 ] || fail_as "$generic"; }

packument="$tmp/packument.json"
step="asking MINDy TimeSaver's install server for the latest release"
if gate_transfer "$packument" -sS -H 'Accept: application/json' -w '%{http_code}' 'https://gate.mindy.build/mts'; then status=$(cat "$tmp/transfer-status"); else fail_transfer "$?"; fi
case "$status" in
	200) ;;
	403) fail_as "$unreachable" ;;
	429) fail_as "$too_many" ;;
	000) fail_as "$unreachable" ;;
	*) fail_as "$generic" ;;
esac
step='checking the latest release details'
grep -q '"name"[[:space:]]*:[[:space:]]*"mts"' "$packument" || fail_as "$unsigned"
tags=$(sed -n 's/.*"dist-tags"[[:space:]]*:[[:space:]]*{\([^}]*\)}.*/\1/p' "$packument" | head -n 1)
version=$(printf '%s\n' "$tags" | sed -n 's/.*"latest"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)
# Repair the installed release. A later version still uses the existing yes-to-update route.
if [ "$writer_setup_pending" = true ]; then version=$writer_setup_version
elif [ "$repairing" = true ] && [ -n "$installed_version" ]; then version=$installed_version; fi
case "$version" in [0-9]*.[0-9]*.[0-9]*) ;; *) fail_as "$unsigned" ;; esac
entry=$(sed -n "s/.*\"$version\"[[:space:]]*:[[:space:]]*{\([^}]*\)}.*/\1/p" "$packument" | head -n 1)
if [ "$windows" = true ]; then integrity=$(printf '%s\n' "$entry" | sed -n 's/.*"windowsIntegrity"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1); else integrity=$(printf '%s\n' "$entry" | sed -n 's/.*"integrity"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1); fi
case "$integrity" in sha512-*) ;; *) fail_as "$unsigned" ;; esac
if [ "${chosen_action:-}" = update ] && [ "$version" = "${installed_version:-}" ] && [ "$writer_setup_pending" = false ]; then
 finished=true
 printf '%s\n' "MINDy TimeSaver is already up to date, at version $version, so nothing has changed. You can carry on using it as you are."
 exit 0
fi

archive="$tmp/mts.tgz"; archive_suffix=; if [ "$windows" = true ]; then archive_suffix=-windows; fi
step='installing the MINDy TimeSaver release'
if gate_transfer "$archive" -sS -w '%{http_code}' "https://gate.mindy.build/mts/-/mts-$version$archive_suffix.tgz"; then status=$(cat "$tmp/transfer-status"); else fail_transfer "$?"; fi
[ "$status" = 200 ] || fail_as "MINDy TimeSaver's install server didn't send it just now. Wait a minute, then type /install-mts again."
step='checking the file matches the release'
# Each check that reads the whole release runs as a recorded step (see held).
held --release-check shasum -a 512 "$archive" >"$tmp/archive-digest" 2>/dev/null || fail_as "$unsigned"
actual=$(sed 's/[[:space:]].*$//' "$tmp/archive-digest")
expected=$(printf '%s\n' "${integrity#sha512-}" | openssl base64 -d -A 2>/dev/null | od -An -tx1 | tr -d ' \n')
[ -n "$actual" ] && [ "$actual" = "$expected" ] || fail_as "$unsigned"
step='checking the install is a signed MINDy TimeSaver release'
entries="$tmp/archive-entries"
details="$tmp/archive-details"
[ "$(wc -c <"$archive" | tr -d ' ')" -le 262144000 ] || fail_as "$unsigned"
held --release-check tar -tzf "$archive" >"$entries" 2>/dev/null || fail_as "$unsigned"
[ "$(wc -l <"$entries" | tr -d ' ')" -le 1024 ] || fail_as "$unsigned"
while IFS= read -r archive_entry; do
	case "$archive_entry" in ''|/*|.|./*|*/./*|*/.|../*|*/../*|*/..|*\\*) fail_as "$unsigned" ;; esac
done <"$entries"
# A case-insensitive disk must not let a later path replace an earlier one.
LC_ALL=C awk '{ name = tolower($0); sub(/\/$/, "", name); if (seen[name]++) exit 1 }' "$entries" || fail_as "$unsigned"
held --release-check tar -tvzf "$archive" >"$details" 2>/dev/null || fail_as "$unsigned"
if grep -Ev '^[-d]' "$details" >/dev/null 2>&1; then fail_as "$unsigned"; fi
awk '$1 ~ /^-/ { if ($5 !~ /^[0-9]+$/ || $5 > 209715200) exit 1; total += $5; if (total > 629145600) exit 1 }' "$details" || fail_as "$unsigned"

checked="$tmp/checked"
mkdir -p "$checked"
held --release-check tar -xOf "$archive" package/release/release-signature.json >"$checked/release-signature.json" 2>/dev/null || fail_as "$unsigned"
held --release-check tar -xOf "$archive" package/release/release-signature.sig >"$checked/release-signature.sig" 2>/dev/null || fail_as "$unsigned"
held --release-check tar -xOf "$archive" package/release/release-manifest.json >"$checked/release-manifest.json" 2>/dev/null || fail_as "$unsigned"
key="$plugin_root/keys/timesaver-release-signature.pem"
[ -f "$key" ] || fail_as "$unsigned"
held --release-check openssl dgst -sha256 -verify "$key" -signature "$checked/release-signature.sig" "$checked/release-signature.json" >/dev/null 2>&1 || fail_as "$unsigned"
grep -q '"packageName":"mts"' "$checked/release-signature.json" || fail_as "$unsigned"
grep -q "\"packageVersion\":\"$version\"" "$checked/release-signature.json" || fail_as "$unsigned"
held --release-check shasum -a 256 "$checked/release-manifest.json" >"$tmp/manifest-digest" 2>/dev/null || fail_as "$unsigned"
manifest_digest=$(sed 's/[[:space:]].*$//' "$tmp/manifest-digest")
signed_manifest=$(sed -n 's/.*"manifestFileDigest":"sha256:\([^"]*\)".*/\1/p' "$checked/release-signature.json" | head -n 1)
[ "$manifest_digest" = "$signed_manifest" ] || fail_as "$unsigned"

mkdir -p "$tmp/unpacked"
held --release-check tar -xzf "$archive" -C "$tmp/unpacked" 2>/dev/null || fail_as "$unsigned"
release="$tmp/unpacked/package/release"
for control in release-manifest.json release-signature.json release-signature.sig; do
 cmp -s "$checked/$control" "$release/$control" || fail_as "$unsigned"
done

step='finding the right version for this computer'
machine=$(uname -m)
# On Windows, Git's bash can be an x64 program running on an Arm PC and then says x86_64. Its system name ends in -ARM64 there.
platform=darwin; bun_name=bun
if [ "${windows:-false}" = true ]; then
 platform=windows; bun_name=bun.exe
 case "$(uname -s)" in *-ARM64) machine=arm64 ;; esac
fi
case "$machine" in arm64|aarch64) arch=arm64 ;; x86_64) arch=x64 ;; *) fail_as "$generic" ;; esac
manifest="$checked/release-manifest.json"
runtime_tail=$(sed -n 's/.*"componentId":"mts-bun-runtime"\(.*\)/\1/p' "$manifest" | sed 's/"componentId".*//' | head -n 1)
runtime_entry=$(printf '%s\n' "$runtime_tail" | sed -n "s|.*\({[^{}]*\"path\":\"mts-install/sealed-parts/bun/$platform-$arch/$bun_name\"[^{}]*}\).*|\1|p" | head -n 1)
bun_digest=$(printf '%s\n' "$runtime_entry" | sed -n 's/.*"fileDigest":"\(sha256:[^"]*\)".*/\1/p')
bun="$release/components/mts-bun-runtime/mts-install/sealed-parts/bun/$platform-$arch/$bun_name"
# Mike approved, 15 November 2026 (Event 4295154).
[ -f "$bun" ] || fail_as "MINDy TimeSaver’s download is missing a part it needs to run on this computer. Please go to https://install.mindy.build/help and follow the instructions there."
held --release-check shasum -a 256 "$bun" >"$tmp/runtime-digest" 2>/dev/null || fail_as "$unsigned"
[ "sha256:$(sed 's/[[:space:]].*$//' "$tmp/runtime-digest")" = "$bun_digest" ] || fail_as "$unsigned"
chmod 700 "$bun" 2>"$tmp/chmod.err" || { remember_tool_error "$?" "$tmp/chmod.err"; fail_as "$generic"; }

# This verifier belongs to setup, not the download. It loads only Bun built-ins.
# Check every listed component and refuse unlisted release files before source loads.
if held --release-check "$bun" -e '
 const fs = require("node:fs"), path = require("node:path"), crypto = require("node:crypto");
 const [release, componentId, firstScript, manifestPath] = process.argv.slice(1);
 const manifest = JSON.parse(fs.readFileSync(manifestPath, "utf8"));
 const components = manifest.components.filter(item => item.componentId === componentId);
 if (components.length !== 1 || components[0].representations.length !== 1) process.exit(1);
 const validPath = value => typeof value === "string" && !value.includes("\\") && !path.isAbsolute(value) && !value.split("/").some(part => !part || part === "." || part === "..");
 const expected = new Map(), ids = new Set();
 for (const component of manifest.components) {
  if (!validPath(component.componentId) || component.componentId.includes("/") || ids.has(component.componentId)) process.exit(1);
  ids.add(component.componentId);
  for (const representation of component.representations) {
   for (const entry of representation.inventory) {
    if (!validPath(entry.path) || !/^sha256:[a-f0-9]{64}$/.test(entry.fileDigest)) process.exit(1);
    const relative = "components/" + component.componentId + "/" + entry.path;
    if (expected.has(relative)) process.exit(1);
    expected.set(relative, entry.fileDigest);
   }
  }
 }
 if (!expected.has("components/" + componentId + "/" + firstScript)) process.exit(1);
 if (!fs.lstatSync(release).isDirectory()) process.exit(1);
 const controls = new Set(["release-manifest.json", "release-signature.json", "release-signature.sig"]);
 const seen = new Set();
 // The builder writes canonical receipt bytes followed by one newline.
 function walk(directory, prefix) {
  for (const name of fs.readdirSync(directory)) {
   const file = path.join(directory, name), relative = prefix + name, info = fs.lstatSync(file);
   if (info.isDirectory()) { walk(file, relative + "/"); continue; }
   if (!info.isFile()) process.exit(1);
   if (controls.has(relative)) continue;
   if (relative === "build-receipt.json") {
    const bytes = fs.readFileSync(file);
    const receipt = bytes[bytes.length - 1] === 10 ? bytes.subarray(0, -1) : bytes;
    const digest = "sha256:" + crypto.createHash("sha256").update(receipt).digest("hex");
    if (digest !== manifest.provenance?.buildReceiptRef) process.exit(1);
    continue;
   }
   if (!expected.has(relative)) process.exit(1);
   const digest = "sha256:" + crypto.createHash("sha256").update(fs.readFileSync(file)).digest("hex");
   if (digest !== expected.get(relative)) process.exit(1);
   seen.add(relative);
  }
 }
 walk(release, "");
 if (seen.size !== expected.size) process.exit(1);
' "$release" mts-engine mts-install/runtime/install-release.ts "$manifest" >/dev/null 2>&1; then :; else fail_as "$unsigned"; fi

installer="$release/components/mts-engine/mts-install/runtime/install-release.ts"

step='finding your saves folder'
read_content_root "$bun" || fail_as "$generic"
if [ ! -f "$state_root/install-transaction.json" ] && { [ -f "$state_root/install-state.json" ] || [ -f "$state_root/kept-saves.json" ]; }; then
 [ -d "$content_root" ] || fail_as "MINDy TimeSaver cannot reach your saves folder $(folder_place). Reconnect its disk or cloud folder, then try again. Your existing saves have not been changed."
fi
step='checking the files inside the release'
# This reads the release only. The installer paths that can change the home
# folder below use the runner and the existing rollback rules.
held --release-check "$bun" "$installer" "$release" "$content_root" "$state_root" --verify-only >/dev/null 2>&1 || fail_as "$unsigned"
# Keep a copy of the note that tells other apps how to open TimeSaver (mtsMemoryRegistrationPath), before
# anything below can write it, so a repair can say when it put that note right. A note that cannot be read
# now is never claimed as repaired.
registration_note="$home/Library/Application Support/MINDY/memories/timesaver.json"
registration_was=absent
if [ -e "$registration_note" ] || [ -L "$registration_note" ]; then
 registration_was=unread
 cp -- "$registration_note" "$tmp/registration-before" 2>/dev/null && registration_was=kept
fi
apps_repaired=false
if [ "$chosen_action" != update ] && [ -f "$state_root/install-transaction.json" ]; then
 if run_owned "$tmp" hold 'checking for an earlier setup' "$bun" -e 'const tx = await Bun.file(process.argv[1]).json(); process.exit(tx.changed.some(item => item.destination === process.argv[2] && item.backup !== null) ? 0 : 1);' "$state_root/install-transaction.json" "$state_root/install-state.json"; then repairing=true; fi
fi
run_owned "$tmp" hold 'checking for an earlier setup' "$bun" "$installer" "$release" "$content_root" "$state_root" --rollback-if-present >"$tmp/recovery.json" 2>/dev/null || fail_as "$generic"
recovered_current=false
if grep -q '"recovery":"finalized"' "$tmp/recovery.json"; then
 install_writes=true
 recovered_version=$(sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^\"]*\)".*/\1/p' "$state_root/install-state.json" | head -n 1)
 [ "$recovered_version" != "$version" ] || recovered_current=true
fi
install_result="$tmp/install.json"
step='installing MINDy TimeSaver'
had_previous=false
if [ "$writer_first_install" = false ] && [ -f "$state_root/install-state.json" ]; then had_previous=true; fi
if [ "$recovered_current" = false ]; then
 run_step "$bun" "$installer" "$release" "$content_root" "$state_root" "$writer_mode" >"$install_result" 2>/dev/null || fail_as "$generic"
 install_writes=true
fi

if [ -f "$install_result" ] && grep -q '"writerMessage"' "$install_result"; then
 # The Writer's words are kept with / and show the app's commands only here, as the person reads them.
 # If the plugin's copy of the swap cannot be loaded, the words are shown as kept, so this step stops setup only where it did before.
 run_step "$bun" -e 'const r=await Bun.file(process.argv[1]).json();if(r.writerMessage){let shown=r.writerMessage;try{shown=(await import(process.argv[2])).shownCommands(shown)}catch{}console.log(shown)}' "$install_result" "$plugin_root/scripts/shown-commands.ts"
 if grep -q '"writerPending":true' "$install_result"; then finished=true; exit 0; fi
fi
marketplace="$state_root/plugin-marketplace"
# A registration that failed is undone, and the person is told whether the app stopped making progress.
app_failed() { app_error=$last_tool_error; app_reason=$generic; [ ! -f "$tmp/app-stalled" ] || app_reason=$app_stalled; rollback_registration || app_reason=$generic; last_tool_error=$app_error; fail_as "$app_reason"; }
installed_marketplace_name='mindy'
installed_plugin_reference='timesaver@mindy'
registered=$account_plugin
step='making MINDy TimeSaver available in your apps'
claude_present=false
codex_present=false
# Claude's installer on Windows leaves its folder off the PATH, but Claude Code names its own program for what it runs.
if [ "${windows:-false}" = true ] && ! command -v claude >/dev/null 2>&1 && [ -n "${CLAUDE_CODE_EXECPATH:-}" ]; then PATH="$PATH:$(dirname "$(cygpath -u "$CLAUDE_CODE_EXECPATH")")"; export PATH; fi
if command -v claude >/dev/null 2>&1; then claude_present=true; fi
# Codex: on PATH, then the program the app names in CODEX_CLI_PATH or, as today's app does, in
# CODEX_APP_RUNTIME_CLI_PATH, then on a Mac the one inside each app, tried in /Applications and then in
# ~/Applications before the next: the ChatGPT app's two before the old Codex app's. On a PC, after the two
# names, the one in the ChatGPT app's registered package (registered_app_codex below). run_app calls codex
# by name, so the folder of the one found goes on the end of PATH. The same places, in the same order, as
# MY-MIND/MY-SYSTEM/utilities/mts-codex-program.ts and mindy-setup.sh: a test holds the three together.
codex_app_programs='ChatGPT.app/Contents/Resources/codex-cli/CodexCLI.app/Contents/MacOS/codex ChatGPT.app/Contents/Resources/codex-cli/bin/codex Codex.app/Contents/Resources/codex'
# Tests name their own folder in place of the computer's root, as the installer does, so no test finds an app on the computer running it.
case "${MTS_SYSTEM_TEST_ROOT:-}" in /*) applications="$MTS_SYSTEM_TEST_ROOT/Applications" ;; *) applications=/Applications ;; esac
case "$home" in /*) home_applications="$home/Applications" ;; *) home_applications=$applications ;; esac
# A whole path to a program named codex, or codex.exe on a PC, whose Windows path is read in the shell's own form
# (left in codex_named).
codex_program_named() {
 codex_named=$1
 if [ "${windows:-false}" = true ]; then
  case "$codex_named" in [A-Za-z]:[\\/]*|[\\/]*) ;; *) return 1 ;; esac
  codex_named=$(cygpath -u "$codex_named" 2>/dev/null) || return 1
 fi
 case "$codex_named" in /*) ;; *) return 1 ;; esac
 case "${codex_named##*/}" in codex) ;; codex.exe) [ "${windows:-false}" = true ] || return 1 ;; *) return 1 ;; esac
 [ -f "$codex_named" ] && [ -x "$codex_named" ]
}
# On a PC the ChatGPT app keeps codex.exe in its own versioned package, never on PATH, and names it only to what it runs
# itself. This leaves in app_codex_folder the folder of the newest package registered to this person that holds one.
# The registry key, the package names and the place inside a package are findWindowsAppCodex's in
# MY-MIND/MY-SYSTEM/utilities/inference.ts: a test holds the two together. A registry that cannot be read means only that
# nothing is found here, and says nothing.
app_packages_key='HKEY_CURRENT_USER\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\Repository\Packages'
app_package_pattern='^OpenAI\.Codex_([0-9]+)\.([0-9]+)\.([0-9]+)\.([0-9]+)_[A-Za-z0-9]+__[a-z0-9]+$'
app_package_codex='app/resources/codex.exe'
registered_app_codex() {
 app_codex_folder=
 # reg.exe by its fixed place, not through the PATH. A test's own folder in place of the computer's root holds that test's
 # stand-in, so this computer's registry is not read then.
 windows_folder=${SYSTEMROOT:-C:\\Windows}
 if [ -n "${MTS_SYSTEM_TEST_ROOT:-}" ]; then windows_folder="$MTS_SYSTEM_TEST_ROOT/Windows"; fi
 if ! windows_folder=$(cygpath -u "$windows_folder" 2>/dev/null); then return 1; fi
 if ! program_files=$(cygpath -u "${ProgramW6432:-${PROGRAMFILES:-${SYSTEMDRIVE:-C:}\\Program Files}}" 2>/dev/null); then return 1; fi
 # Git Bash would turn /f and /k into paths, so its rewriting is switched off for this one call. reg.exe exits 1 both when no
 # package matches and when it cannot read the key: nothing is found either way. Its closing line is in the PC's own
 # language and is never read.
 if ! registry_lines=$(MSYS2_ARG_CONV_EXCL='*' "$windows_folder/System32/reg.exe" query "$app_packages_key" /f OpenAI.Codex_ /k 2>/dev/null </dev/null); then return 1; fi
 # Newest first, each part of the version by number: 26.1218 is newer than 26.999. The first part follows "Codex_".
 if ! app_packages=$({ printf '%s\n' "$registry_lines" | tr -d '\r' | while IFS= read -r registry_line; do
   case "$registry_line" in ("$app_packages_key"\\*) printf '%s\n' "${registry_line#"$app_packages_key"\\}" ;; esac
  done | LC_ALL=C grep -E "$app_package_pattern" | LC_ALL=C /usr/bin/sort -s -t . -k 2.7,2nr -k 3,3nr -k 4,4nr -k 5,5nr; } 2>/dev/null); then return 1; fi
 for app_package in $app_packages; do
  app_package_program="$program_files/WindowsApps/$app_package/$app_package_codex"
  if [ -f "$app_package_program" ] && [ -x "$app_package_program" ]; then app_codex_folder=${app_package_program%/*}; return 0; fi
 done
 return 1
}
# Whether the ChatGPT app is on this computer. On a PC its registered package tells, looked for even when codex itself is
# found another way. On a Mac its own copy of codex tells, below.
app_codex_folder=
chatgpt_app_present=false
if [ "${windows:-false}" = true ] && registered_app_codex; then chatgpt_app_present=true; fi
codex_folder=
# True when codex is neither on PATH nor named by the app setup runs in: one found then was found only inside an app.
codex_only_in_app=false
if ! command -v codex >/dev/null 2>&1; then
 for codex_value in "${CODEX_CLI_PATH:-}" "${CODEX_APP_RUNTIME_CLI_PATH:-}"; do
  if codex_program_named "$codex_value"; then codex_folder=${codex_named%/*}; break; fi
 done
 if [ -z "$codex_folder" ]; then codex_only_in_app=true; fi
 if [ -z "$codex_folder" ] && [ "${windows:-false}" = false ]; then
  for app_program in $codex_app_programs; do
   for app_folder in "$applications" "$home_applications"; do
    if [ -z "$codex_folder" ] && [ -f "$app_folder/$app_program" ] && [ -x "$app_folder/$app_program" ]; then codex_folder="$app_folder/${app_program%/codex}"; fi
   done
  done
 fi
 if [ -z "$codex_folder" ]; then codex_folder=$app_codex_folder; fi
 if [ -n "$codex_folder" ]; then PATH="$PATH:$codex_folder"; export PATH; fi
fi
if command -v codex >/dev/null 2>&1; then codex_present=true; fi
# The old Codex app alone is not the ChatGPT app.
if [ "${windows:-false}" = false ]; then
 for app_program in $codex_app_programs; do
  case "$app_program" in ChatGPT.app/*) ;; *) continue ;; esac
  for app_folder in "$applications" "$home_applications"; do
   if [ -f "$app_folder/$app_program" ] && [ -x "$app_folder/$app_program" ]; then chatgpt_app_present=true; fi
  done
 done
fi

old_public_timesaver() {
 # An unreadable or unfamiliar source leaves this registration alone.
 run_app "$1" plugin marketplace list --json >"$tmp/marketplaces-$1.json" 2>/dev/null || return 1
 held "$bun" -e '
  const [app, path] = process.argv.slice(1);
  const listing = await Bun.file(path).json();
  const entries = app === "claude" ? listing : listing.marketplaces;
  const old = Array.isArray(entries) && entries.find(entry => entry.name === "timesaver");
  const repository = "The-Monday-Stack/mindy-timesaver";
  const gitSources = [repository, `https://github.com/${repository}`, `https://github.com/${repository}.git`, `git@github.com:${repository}.git`];
  const matches = app === "claude"
   ? old?.source === "github" && old.repo === repository
   : old?.marketplaceSource?.sourceType === "git" && gitSources.includes(old.marketplaceSource.source);
  process.exit(matches ? 0 : 1);
 ' "$1" "$tmp/marketplaces-$1.json" >/dev/null 2>&1
}

remove_old_registration() {
	# The old content and state folders remain untouched. Only app registrations go.
	if [ "$claude_present" = true ]; then
		if old_public_timesaver claude; then
			run_app claude plugin uninstall timesaver@timesaver --scope user >/dev/null 2>&1 || :
			run_app claude plugin marketplace remove timesaver --scope user >/dev/null 2>&1 || :
		fi
		run_app claude plugin uninstall timesaver@timesaver-marketplace --scope user >/dev/null 2>&1 || :
		run_app claude plugin marketplace remove timesaver-marketplace --scope user >/dev/null 2>&1 || :
		run_app claude plugin uninstall timecone@timecone-marketplace --scope user >/dev/null 2>&1 || :
		run_app claude plugin uninstall timecone@timecone --scope user >/dev/null 2>&1 || :
		run_app claude plugin marketplace remove timecone-marketplace --scope user >/dev/null 2>&1 || :
		run_app claude plugin marketplace remove timecone --scope user >/dev/null 2>&1 || :
	fi
	if [ "$codex_present" = true ]; then
		if old_public_timesaver codex; then
			run_app codex plugin remove timesaver@timesaver --json >/dev/null 2>&1 || :
			run_app codex plugin marketplace remove timesaver --json >/dev/null 2>&1 || :
		fi
		run_app codex plugin remove timesaver@timesaver-marketplace --json >/dev/null 2>&1 || :
		run_app codex plugin marketplace remove timesaver-marketplace --json >/dev/null 2>&1 || :
		run_app codex plugin remove timecone@timecone-marketplace --json >/dev/null 2>&1 || :
		run_app codex plugin remove timecone@timecone --json >/dev/null 2>&1 || :
		run_app codex plugin marketplace remove timecone-marketplace --json >/dev/null 2>&1 || :
		run_app codex plugin marketplace remove timecone --json >/dev/null 2>&1 || :
	fi
}

claude_added=false
codex_added=false
claude_enabled=false
codex_enabled=false
# True once this run has put TimeSaver in Codex's plugins where none was on before.
codex_newly_on=false
has_public_plugin() {
 public_plugin_listed=false
 # On a PC an app's progress cannot be seen, so one that can be left out has two minutes to answer this first question.
 if [ "$1" = codex ] && [ "${windows:-false}" = true ] && [ "${codex_can_be_left_out:-false}" = true ]; then app_watch=answer; fi
 if ! run_app "$1" plugin list --json >"$tmp/plugins-$1.json" 2>/dev/null; then app_watch=watch; return 1; fi
 app_watch=watch
 public_plugin_listed=true
 held "$bun" -e '
  const [app, path] = process.argv.slice(1), listing = await Bun.file(path).json();
  const entries = app === "claude" ? listing : listing.installed;
  const prior = Array.isArray(entries) && entries.find(entry => ["timesaver@mindy-memory", "timesaver@timesaver-marketplace"].includes(entry.id ?? entry.pluginId));
  await Bun.write(path + ".restore", prior ? prior.id ?? prior.pluginId : "");
  process.exit(Array.isArray(entries) && entries.some(entry => entry.enabled !== false && (["timesaver@mindy", ...(app === "claude" ? ["timesaver@synced"] : [])].includes(entry.id ?? entry.pluginId)) && (() => { const [major, minor] = String(entry.version ?? "0.0.0").split(".").map(Number); return major > 1 || major === 1 && minor >= 1; })()) ? 0 : 1);
 ' "$1" "$tmp/plugins-$1.json" >/dev/null 2>&1
}
# Read from the app's own list before setup changes anything there: true only when no TimeSaver plugin was
# on in that app, so putting it back or switching it on is a repair to tell. A list that could not be read,
# or a TimeSaver plugin that was on but older (an update), claims nothing.
timesaver_was_off_in() {
 [ "$public_plugin_listed" = true ] || return 1
 held "$bun" -e '
  const [app, path] = process.argv.slice(1), listing = await Bun.file(path).json();
  const entries = app === "claude" ? listing : listing?.installed;
  process.exit(Array.isArray(entries) && !entries.some(entry => entry?.enabled !== false && /^(?:timesaver|timecone)@/.test(String(entry?.id ?? entry?.pluginId))) ? 0 : 1);
 ' "$1" "$tmp/plugins-$1.json" >/dev/null 2>&1
}
ensure_public_marketplace() {
 public_listed=false
 if run_app "$1" plugin marketplace list --json >"$tmp/public-marketplaces-$1.json" 2>/dev/null; then public_listed=true; fi
 public_list_error=${last_tool_error:-}
 # Codex can keep a clone after its registration is gone. That clone is absent
 # from the list but still reserves its name when another source is added.
 if held "$bun" -e '
  const [app, path, listed] = process.argv.slice(1);
  const retired = source => typeof source === "string" && /^(?:https:\/\/github\.com\/|git@github\.com:)?The-Monday-Stack\/mindy-plugin(?:\.git)?$/i.test(source);
  if (app === "claude") {
   const entry = listed === "true" ? (await Bun.file(path).json()).find(row => row.name === "mindy") : undefined;
   process.exit(entry?.source === "github" && retired(entry.repo) || entry?.source === "git" && retired(entry.url) ? 0 : 1);
  }
  const { join } = require("node:path");
  const root = process.env.CODEX_HOME || join(process.env.HOME, ".codex");
  const config = Bun.file(join(root, "config.toml"));
  let configured;
  try { configured = Bun.TOML.parse(await config.text())?.marketplaces?.["mindy"]; } catch {}
  if (configured) process.exit(configured.source_type === "git" && retired(configured.source) ? 0 : 1);
  const entry = listed === "true" ? (await Bun.file(path).json()).marketplaces?.find(row => row.name === "mindy") : undefined;
  if (entry) process.exit(entry.marketplaceSource?.sourceType === "git" && retired(entry.marketplaceSource.source) ? 0 : 1);
  const gitConfig = Bun.file(join(root, ".tmp/marketplaces/mindy/.git/config"));
  if (!(await gitConfig.exists())) process.exit(1);
  let inOrigin = false, origin;
  for (const line of (await gitConfig.text()).split(/\r?\n/)) {
   if (/^\s*\[/.test(line)) inOrigin = /^\s*\[remote\s+"origin"\]\s*$/i.test(line);
   else if (inOrigin) { const url = line.match(/^\s*url\s*=\s*(.*?)\s*$/i); if (url) origin = url[1]; }
  }
  const current = source => listed === "true" && typeof source === "string" && /^(?:https:\/\/github\.com\/|git@github\.com:)?The-Monday-Stack\/Mindy(?:\.git)?$/i.test(source);
  process.exit(retired(origin) || current(origin) ? 0 : 1);
 ' "$1" "$tmp/public-marketplaces-$1.json" "$public_listed" >/dev/null 2>&1; then
  # Rollback does not restore the retired repository: re-adding it serves nobody.
  if [ "$1" = claude ]; then run_app claude plugin marketplace remove mindy --scope user >/dev/null 2>&1 || return 1
  else run_app codex plugin marketplace remove mindy --json >/dev/null 2>&1 || return 1; fi
  run_app "$1" plugin list --json >"$tmp/plugins-$1.json" 2>/dev/null || return 1
  run_app "$1" plugin marketplace list --json >"$tmp/public-marketplaces-$1.json" 2>/dev/null || return 1
  public_listed=true
 fi
 if [ "$public_listed" != true ]; then last_tool_error=$public_list_error; return 1; fi
 if held "$bun" -e '
  const [app, path] = process.argv.slice(1), listing = await Bun.file(path).json();
  const entries = app === "claude" ? listing : listing.marketplaces;
  process.exit(Array.isArray(entries) && entries.some(entry => entry.name === "mindy") ? 0 : 1);
 ' "$1" "$tmp/public-marketplaces-$1.json" >/dev/null 2>&1; then
  if [ "$1" = claude ]; then run_app claude plugin marketplace update mindy >/dev/null 2>&1
  elif held "$bun" -e 'const value = await Bun.file(process.argv[1]).json(); process.exit(value.marketplaces.find(row => row.name === "mindy")?.marketplaceSource?.sourceType === "git" ? 0 : 1);' "$tmp/public-marketplaces-codex.json"; then run_app codex plugin marketplace upgrade mindy --json >/dev/null 2>&1
  else return 0; fi
  return $?
 fi
 if [ "$1" = claude ]; then run_app claude plugin marketplace add The-Monday-Stack/Mindy --scope user >/dev/null 2>&1
 else run_app codex plugin marketplace add https://github.com/The-Monday-Stack/Mindy.git --json >/dev/null 2>&1; fi
}
remove_private_copy() {
 if [ "$claude_present" = true ]; then
  if run_app claude plugin list --json >"$tmp/legacy-claude.json" 2>/dev/null && held "$bun" -e 'const rows = await Bun.file(process.argv[1]).json(); process.exit(rows.some(row => row.id === "timesaver@mindy-memory") ? 0 : 1);' "$tmp/legacy-claude.json"; then
   run_app claude plugin uninstall timesaver@mindy-memory --scope user >/dev/null 2>&1 || return 1
  fi
  run_app claude plugin marketplace remove mindy-memory --scope user >/dev/null 2>&1 || :
 fi
 if [ "$codex_present" = true ]; then
  if run_app codex plugin list --json >"$tmp/legacy-codex.json" 2>/dev/null && held "$bun" -e 'const value = await Bun.file(process.argv[1]).json(); process.exit(value.installed.some(row => row.pluginId === "timesaver@mindy-memory") ? 0 : 1);' "$tmp/legacy-codex.json"; then
   if ! run_app codex plugin remove timesaver@mindy-memory --json >/dev/null 2>&1; then codex_failed; return 0; fi
  fi
  run_app codex plugin marketplace remove mindy-memory --json >/dev/null 2>&1 || :
 fi
}
rollback_registration() {
 registration_error=$last_tool_error
 registration_status=0
 rollback_registration_commands || registration_status=$?
 if [ "$registration_status" != 0 ]; then
  registration_rollback_error=$last_tool_error
  [ -n "$registration_rollback_error" ] || registration_rollback_error="command exited with status $registration_status"
 fi
 last_tool_error=$registration_error
 return "$registration_status"
}
rollback_registration_commands() {
 if [ "$claude_added" = true ]; then run_app claude plugin uninstall "$installed_plugin_reference" --scope user >/dev/null 2>&1 || :; fi
 if [ "$codex_added" = true ]; then run_app codex plugin remove "$installed_plugin_reference" --json >/dev/null 2>&1 || :; fi
 if [ "$claude_enabled" = true ]; then run_app claude plugin disable "$installed_plugin_reference" --scope user >/dev/null 2>&1 || :; fi
 # Codex 0.164.0 has no plugin-disable command. An existing plugin that
 # setup switched on (codex_enabled) stays installed and on during rollback.
 run_step "$bun" "$installer" "$release" "$content_root" "$state_root" --rollback >/dev/null 2>&1 || return 1
 if [ "$had_previous" = true ]; then
  for app in claude codex; do
   if [ -s "$tmp/plugins-$app.json.restore" ]; then
    prior_reference=$(cat "$tmp/plugins-$app.json.restore")
    if [ "$app" = claude ]; then { run_app_in "$content_root" claude plugin marketplace add "$marketplace" --scope user >/dev/null 2>&1 && run_app_in "$content_root" claude plugin install "$prior_reference" --scope user >/dev/null 2>&1; } || return 1
    else { run_app_in "$content_root" codex plugin marketplace add "$marketplace" --json >/dev/null 2>&1 && run_app_in "$content_root" codex plugin add "$prior_reference" --json >/dev/null 2>&1; } || return 1; fi
   fi
  done
 fi
}

if [ "$claude_present" = true ] && [ "$account_plugin" = false ]; then
 if ! has_public_plugin claude; then
  claude_was_off=false
  if timesaver_was_off_in claude; then claude_was_off=true; fi
  if ! ensure_public_marketplace claude; then app_failed; fi
  if held "$bun" -e 'const value = await Bun.file(process.argv[1]).json(); process.exit(value.some(row => row.id === "timesaver@mindy") ? 0 : 1);' "$tmp/plugins-claude.json"; then
   if ! run_app_in "$content_root" claude plugin update "$installed_plugin_reference" --scope user >/dev/null 2>&1; then app_failed; fi
   if held "$bun" -e 'const value = await Bun.file(process.argv[1]).json(); process.exit(value.some(row => row.id === "timesaver@mindy" && row.enabled === false) ? 0 : 1);' "$tmp/plugins-claude.json"; then
    if ! run_app_in "$content_root" claude plugin enable "$installed_plugin_reference" --scope user >/dev/null 2>&1; then app_failed; fi
    claude_enabled=true
   fi
  else
   if ! run_app_in "$content_root" claude plugin install "$installed_plugin_reference" --scope user >/dev/null 2>&1; then app_failed; fi
   claude_added=true
  fi
  if [ "$claude_was_off" = true ]; then apps_repaired=true; fi
 fi
 registered=true
fi
# A person who started setup from Claude did not ask about an app that merely has a codex inside it, so that app cannot stop
# them (Deckard, 25 December 2026). When its part fails and TimeSaver is in Claude to finish with, codex_failed leaves the
# app out, as if no codex had been found: nothing later here asks it or tells of it, and the next setup tries it again.
# Every other codex, and every other person, keeps the stop.
codex_can_be_left_out=false
if [ "$codex_only_in_app" = true ] && [ "$registered" = true ] && started_from_claude; then codex_can_be_left_out=true; fi
apps_repaired_before_codex=${apps_repaired:-false}
codex_failed() {
 if [ "$codex_can_be_left_out" = false ]; then app_failed; fi
 # A plugin this run put there goes again. TimeSaver that was there before stays.
 if [ "$codex_added" = true ]; then
  if ! run_app codex plugin remove "$installed_plugin_reference" --json >/dev/null 2>&1; then :; fi
 fi
 # A later rollback asks this app for nothing either.
 rm -f "$tmp/plugins-codex.json.restore"
 codex_present=false; codex_added=false; codex_enabled=false; codex_newly_on=false
 apps_repaired=$apps_repaired_before_codex
 last_tool_error=
}
if [ "$codex_present" = true ]; then
 if ! has_public_plugin codex; then
  codex_was_off=false
  if timesaver_was_off_in codex; then codex_was_off=true; fi
  if [ "$codex_can_be_left_out" = true ] && [ "$public_plugin_listed" = false ]; then codex_failed
  elif ! ensure_public_marketplace codex; then codex_failed
  elif ! run_app_in "$content_root" codex plugin add "$installed_plugin_reference" --json >/dev/null 2>&1; then
   # An add that stopped part way can have left some of the plugin in an app that had none.
   if [ "$codex_can_be_left_out" = true ] && held "$bun" -e 'const value = await Bun.file(process.argv[1]).json(); process.exit(Array.isArray(value?.installed) && !value.installed.some(row => row.pluginId === "timesaver@mindy") ? 0 : 1);' "$tmp/plugins-codex.json" >/dev/null 2>&1; then codex_added=true; fi
   codex_failed
  elif held "$bun" -e 'const value = await Bun.file(process.argv[1]).json(); process.exit(value.installed.some(row => row.pluginId === "timesaver@mindy") ? 0 : 1);' "$tmp/plugins-codex.json"; then
   if held "$bun" -e 'const value = await Bun.file(process.argv[1]).json(); process.exit(value.installed.some(row => row.pluginId === "timesaver@mindy" && row.enabled === false) ? 0 : 1);' "$tmp/plugins-codex.json"; then codex_enabled=true; fi
  else
   codex_added=true
  fi
  if [ "$codex_present" = true ] && [ "$codex_was_off" = true ]; then apps_repaired=true; codex_newly_on=true; fi
 fi
 registered=true
fi
if [ "$registered" != true ]; then rollback_registration || :; fail_as "$generic"; fi
remove_private_copy || app_failed
remove_old_registration
# A person's own reports-off setting, kept through a removal, is never switched back on by installing again.
reports_kept_off=false
if reports_set_off; then reports_kept_off=true; fi
if [ "$had_previous" = false ] && [ "$reports_kept_off" = false ]; then
 run_step /usr/bin/env MINDY_INSTALLER_REPORTS=1 MTS_STATE_ROOT="$state_root" "$bun" "$content_root/timesaver-install/runtime/privacy.ts" reports-on >/dev/null 2>&1 || { rollback_registration || :; fail_as "$generic"; }
fi
run_step "$bun" "$installer" "$release" "$content_root" "$state_root" --finalize >/dev/null 2>&1 || { rollback_registration || :; fail_as "$generic"; }
# Refreshing Events cannot undo a successful install or update.
(trap '' HUP INT TERM; /usr/bin/env MTS_CONTENT_ROOT="$content_root" "$bun" "$content_root/timesaver-install/runtime/refresh-events-option.ts" || :) </dev/null >/dev/null 2>&1 8>&- &
if [ "${chosen_action:-}" != update ] && [ "$repairing" = false ]; then printf '%s\n' '{"stage":"chat-keeping"}' >"$state_root/setup-progress.json"; fi

if [ -f "$state_root/memory-note-warning.txt" ]; then shown_words <"$state_root/memory-note-warning.txt"; rm -f "$state_root/memory-note-warning.txt"; fi
finished=true
# An update ends here: the welcome and the setup messages are for a first install.
if [ "${chosen_action:-}" = update ]; then
 printf '%s\n' "MINDy TimeSaver is now updated to version $version. Start a new session to use the new version."
 if [ "${reports_kept_off:-false}" = true ]; then printf '%s\n' "$reports_still_off" | shown_words; fi
 tell_chatgpt_app_hooks
 exit 0
fi
if [ "$repairing" = true ]; then
 printf '%s\n' "MINDy TimeSaver is already installed $(folder_place)."
 # Laying the same signed release again is not a repair to tell. Putting back the note other apps read, or
 # TimeSaver's plugin where it was missing or off in an app, is.
 if [ -f "$registration_note" ] && [ ! -L "$registration_note" ]; then
  case "$registration_was" in
   absent) apps_repaired=true ;;
   # Only cmp's 1 (the bytes differ) is a change. A comparison that could not read (2 or more) claims nothing.
   kept) note_compared=0; cmp -s "$tmp/registration-before" "$registration_note" || note_compared=$?; if [ "$note_compared" = 1 ]; then apps_repaired=true; fi ;;
  esac
 fi
 if [ "$apps_repaired" = true ]; then printf '%s\n' "$registration_repaired"; fi
 if [ "${reports_kept_off:-false}" = true ]; then printf '%s\n' "$reports_still_off" | shown_words; fi
 show_help
 tell_chatgpt_app_hooks
 printf '\n%s\n' "$update_offer"
 exit 0
fi
printf '%s\n' "MINDy TimeSaver is now $(folder_place)."
print_welcome
tell_chatgpt_app_hooks
printf '%s\n' "If you need help, type /mindyteam and your message." | shown_words
if [ "${reports_kept_off:-false}" = true ]; then printf '%s\n' "$reports_still_off" | shown_words; fi

if [ "$account_plugin" = false ]; then printf "MTS_HOST_UI=%s\n" "$(host_ui)"; fi
