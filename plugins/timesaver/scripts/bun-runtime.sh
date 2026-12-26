#!/bin/sh
set -eu

# Mike approved, 15 November 2026 (Event 4295154).
[ -n "${HOME:-}" ] || { printf '%s\n' "Sorry, MINDy TimeSaver couldn’t find your home folder, so it stopped before it could run. Please start a new session and try again. If you see this message again, go to https://install.mindy.build/help and follow the instructions there." >&2; exit 1; }

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
export MTS_PRODUCT=mts
export MTS_STATE_ROOT="${MTS_STATE_ROOT:-$HOME/.timesaver}"
export MTS_RUNTIME_SCRATCH_DIR="${MTS_RUNTIME_SCRATCH_DIR:-$MTS_STATE_ROOT/runtime-scratch}"

bun="$MTS_STATE_ROOT/bin/bun"
session_start=false
case "${1:-}" in session-start.ts|*/session-start.ts) session_start=true ;; esac
# Codex runs this session start only while it trusts TimeSaver's hooks. Before
# anything below can stop it, note that it ran, for which chat and when, so
# timesaver-install/runtime/codex-hooks-check.ts can tell when the hooks stopped.
# Codex sets PLUGIN_ROOT for its hooks and no CLAUDE_PROJECT_DIR, which Claude Code sets.
# Only small shell tools run here, and nothing here can stop the session start.
codex_session_start=false
codex_input=
note_codex_session_start() {
 [ -d "$MTS_STATE_ROOT" ] && [ ! -L "$MTS_STATE_ROOT" ] || return 0
 # Removal leaves removed.json after Keep and Delete, and remove-transaction.json while it runs.
 # Nothing reads the note then, and setting TimeSaver up again clears both.
 for codex_removal in removed.json remove-transaction.json; do
  [ ! -e "$MTS_STATE_ROOT/$codex_removal" ] && [ ! -L "$MTS_STATE_ROOT/$codex_removal" ] || return 0
 done
 codex_ran="$MTS_STATE_ROOT/codex-hooks-ran"
 (umask 077 && mkdir -p "$codex_ran") 2>/dev/null && [ ! -L "$codex_ran" ] || return 0
 # Codex gives the chat's id as session_id in the hook's input.
 codex_chat=$(printf '%s' "$codex_input" | tr -d '\r\n' | sed -n 's/.*"session_id"[[:space:]]*:[[:space:]]*"\([0-9A-Fa-f-]*\)".*/\1/p')
 [ -n "$codex_chat" ] || codex_chat=${CODEX_THREAD_ID:-}
 codex_chat=$(printf '%s' "$codex_chat" | tr 'A-F' 'a-f')
 case "$codex_chat" in *[!0-9a-f-]*) codex_chat= ;; ????????-????-????-????-????????????) ;; *) codex_chat= ;; esac
 # printf, not ":", so a file that cannot be made cannot end a shell such as dash.
 [ -z "$codex_chat" ] || { printf "" >"$codex_ran/$codex_chat"; } 2>/dev/null || :
 codex_now=$(date +%s 2>/dev/null) || codex_now=
 case "$codex_now" in
  ''|*[!0-9]*) ;;
  *) { printf '%s\n' "$codex_now" >"$codex_ran/last-ran.$$" && mv -f "$codex_ran/last-ran.$$" "$codex_ran/last-ran"; } 2>/dev/null || rm -f "$codex_ran/last-ran.$$" 2>/dev/null ;;
 esac
 # Forget chats older than 90 days, at most once a day.
 if [ ! -f "$codex_ran/pruned" ] || [ -n "$(find "$codex_ran/pruned" -mtime +0 2>/dev/null)" ]; then
  { printf "" >"$codex_ran/pruned"; } 2>/dev/null || :
  find "$codex_ran" -type f -name '????????-????-????-????-????????????' -mtime +90 -exec rm -f {} + 2>/dev/null
 fi
 return 0
}
if [ "$session_start" = true ] && [ -n "${PLUGIN_ROOT:-}" ] && [ -z "${CLAUDE_PROJECT_DIR:-}" ]; then
 codex_session_start=true
 [ -t 0 ] || codex_input=$(cat 2>/dev/null) || codex_input=
 note_codex_session_start || :
fi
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
# What import-old-memory prints is kept by the program that asked for it and shown again later,
# perhaps in another app, so this launcher's own messages for it keep / and that program swaps them there.
case "${1:-}:${2:-}" in timesaver-install/runtime/memory.ts:import-old-memory) shown=cat ;; *) shown=shown_words ;; esac
setup_missing() {
 [ "$session_start" != true ] || exit 0
 printf '%s\n' "Sorry, MINDy TimeSaver isn’t fully set up on this computer. Please type /install-mts to finish setup, then try again." | "$shown" >&2
 exit 1
}
[ -f "$bun" ] && [ ! -L "$bun" ] && [ -x "$bun" ] || setup_missing

content_root=${MTS_CONTENT_ROOT:-}
if [ -z "$content_root" ] && [ -f "$MTS_STATE_ROOT/install-state.json" ]; then
 content_root=$(cd "$MTS_STATE_ROOT" && "$bun" -e 'const state = await Bun.file(process.argv[1]).json(); process.stdout.write(typeof state.contentRoot === "string" ? state.contentRoot : process.env.HOME + "/timesaver");' "$MTS_STATE_ROOT/install-state.json")
fi
if [ -z "$content_root" ]; then setup_missing; fi
folder_place() {
 folder_name=${content_root##*/}
 parent_place=${content_root%/*}
 case "$content_root" in
  "$HOME/timesaver") printf '%s' 'in a folder called timesaver in your home folder'; return ;;
 esac
 case "$parent_place" in
  "$HOME") printf 'in a folder called %s in your home folder' "$folder_name" ;;
  "$HOME/Desktop") printf 'on your Desktop, in a folder called %s' "$folder_name" ;;
  "$HOME/Documents") printf 'in your Documents, in a folder called %s' "$folder_name" ;;
  "$HOME/Library/CloudStorage/GoogleDrive-"*"/My Drive") printf 'in your Google Drive, in a folder called %s' "$folder_name" ;;
  "$HOME/Library/CloudStorage/GoogleDrive-"*"/My Drive/"*) printf 'in your Google Drive, inside %s, in a folder called %s' "$(printf '%s' "${parent_place#*/My Drive/}" | sed 's|/|, then |g')" "$folder_name" ;;
  "$HOME/Library/CloudStorage/Dropbox"|"$HOME/Library/CloudStorage/Dropbox/"*|"$HOME/Library/CloudStorage/Dropbox-"*|"$HOME/Library/CloudStorage/OneDrive"|"$HOME/Library/CloudStorage/OneDrive/"*|"$HOME/Library/CloudStorage/OneDrive-"*)
   cloud_place=${parent_place#"$HOME/Library/CloudStorage/"}
   provider_root=${cloud_place%%/*}
   case "$provider_root" in
    Dropbox|Dropbox-*) provider_name=Dropbox ;;
    OneDrive|OneDrive-*) provider_name=OneDrive ;;
   esac
   if [ "$cloud_place" = "$provider_root" ]; then
    printf 'in your %s, in a folder called %s' "$provider_name" "$folder_name"
   else
    printf 'in your %s, inside %s, in a folder called %s' "$provider_name" "$(printf '%s' "${cloud_place#*/}" | sed 's|/|, then |g')" "$folder_name"
   fi
   ;;
  "$HOME/Library/Mobile Documents/com~apple~CloudDocs") printf 'in your iCloud Drive, in a folder called %s' "$folder_name" ;;
  "$HOME/Library/Mobile Documents/com~apple~CloudDocs/"*) printf 'in your iCloud Drive, inside %s, in a folder called %s' "$(printf '%s' "${parent_place#*/com~apple~CloudDocs/}" | sed 's|/|, then |g')" "$folder_name" ;;
  "$HOME"/*) printf 'in your home folder, inside %s, in a folder called %s' "$(printf '%s' "${parent_place#"$HOME"/}" | sed 's|/|, then |g')" "$folder_name" ;;
  /Volumes/*) printf 'on %s, in a folder called %s' "$(printf '%s' "${parent_place#/Volumes/}" | sed 's|/|, then |g')" "$folder_name" ;;
  *) printf 'in a folder called %s, inside %s' "$folder_name" "${parent_place##*/}" ;;
 esac
}

folder_unreachable() {
 printf '%s\n' 'MTS_SAVE_REFUSED' "MINDy TimeSaver cannot reach your saves folder $(folder_place). Reconnect its disk or cloud folder, then try again. Your existing saves have not been changed." >&2
 exit 1
}
if [ ! -d "$content_root" ]; then folder_unreachable; fi
if [ ! -r "$content_root/timesaver.json" ]; then
 [ "$session_start" != true ] || exit 0
 printf '%s\n' 'MTS_SAVE_REFUSED' "Sorry, MINDy TimeSaver couldn’t do that because it needs an update. Please type /install-mts to update TimeSaver, then try again." | "$shown" >&2
 exit 1
fi
if MTS_CONTENT_ROOT=$(CDPATH= cd -- "$content_root" 2>/dev/null && pwd); then :; else folder_unreachable; fi
export MTS_CONTENT_ROOT
# Only this installed launch explicitly enables native writer notifications.
cd "$MTS_CONTENT_ROOT"

# Setting commands and session start run even while saving is off.
# Manual writers need the app's session id. Capture and scheduled compression need only the current setting.
case "${1:-}:${2:-}" in
 timesaver-install/runtime/memory.ts:write-memory|timesaver-install/runtime/memory.ts:save-chat|timesaver-install/runtime/memory.ts:landmark)
  if [ "${2:-}" = write-memory ] && [ "${3:-}" = --quote-labels ] && [ "$#" -eq 3 ]; then :; else
   if "$bun" "$MTS_CONTENT_ROOT/timesaver-install/runtime/privacy.ts" save-check "$@"; then :; else
    status=$?
    case "$status" in 2) exit 0 ;; *) exit 1 ;; esac
   fi
  fi
 ;;
 timesaver-install/runtime/memory.ts:*) ;;
 *)
case "${1:-}" in
 timesaver-install/runtime/writer-install.ts|*/person-writer-process.ts|*/privacy.ts|*/session-start.ts|timesaver-install/runtime/codex-hooks-check.ts|timesaver-install/runtime/claim-events.ts|timesaver-install/runtime/read-memory.ts|timesaver-install/runtime/read-events.ts|timesaver-install/runtime/remove.ts|timesaver-install/runtime/move.ts|timesaver-install/runtime/import-old-memory.ts|timesaver-install/runtime/team-message.ts|MY-MIND/MY-SYSTEM/utilities/mindy-search.ts|MY-MIND/MY-SYSTEM/utilities/claude-chat-keeping.ts|bin/save-failure.ts) ;;
 *)
  if [ "${2:-}" = --quote-labels ] && [ "$#" -eq 2 ]; then :; else
   case "${1:-}" in
    *timesaver-capture-worker.ts|\
    MY-MIND/MY-SYSTEM/daemons/DailyCompress.daemon.ts|MY-MIND/MY-SYSTEM/daemons/WeeklyCompress.daemon.ts|MY-MIND/MY-SYSTEM/daemons/MonthlyCompress.daemon.ts|MY-MIND/MY-SYSTEM/daemons/QuarterlyCompress.daemon.ts|MY-MIND/MY-SYSTEM/daemons/YearlyCompress.daemon.ts|\
    "$MTS_CONTENT_ROOT"/MY-MIND/MY-SYSTEM/daemons/DailyCompress.daemon.ts|"$MTS_CONTENT_ROOT"/MY-MIND/MY-SYSTEM/daemons/WeeklyCompress.daemon.ts|"$MTS_CONTENT_ROOT"/MY-MIND/MY-SYSTEM/daemons/MonthlyCompress.daemon.ts|"$MTS_CONTENT_ROOT"/MY-MIND/MY-SYSTEM/daemons/QuarterlyCompress.daemon.ts|"$MTS_CONTENT_ROOT"/MY-MIND/MY-SYSTEM/daemons/YearlyCompress.daemon.ts) gate=check ;;
    *) gate=save-check ;;
   esac
   if [ "$gate" = check ]; then
    if "$bun" "$MTS_CONTENT_ROOT/timesaver-install/runtime/privacy.ts" check ""; then :; else
     status=$?
     case "$status" in 2) exit 0 ;; *) exit 1 ;; esac
    fi
   else
    if "$bun" "$MTS_CONTENT_ROOT/timesaver-install/runtime/privacy.ts" save-check "$@"; then :; else
     status=$?
     case "$status" in 2) exit 0 ;; *) exit 1 ;; esac
    fi
   fi
  fi
 ;;
esac
 ;;
esac
case "${1:-}" in
 timesaver-install/runtime/memory.ts)
  case "${2:-}" in
   save-chat|landmark) exec "$bun" timesaver-install/runtime/privacy.ts save-run "$@" ;;
  esac
  exec "$bun" "$@" ;;
 MY-MIND/MY-SYSTEM/utilities/transcript.ts)
  exec "$bun" timesaver-install/runtime/privacy.ts save-run "$@" ;;
esac
# A Codex session start gets the same input Codex gave this launcher.
if [ "$codex_session_start" = true ]; then printf '%s' "$codex_input" | "$bun" "$@"; exit $?; fi
exec "$bun" "$@"
