---
name: timesaver-remove
description: Use /timesaver-remove to remove MINDY TimeSaver and choose whether to keep your saved sessions.
user-invocable: true
---

Never use an em dash. Name no app the person is not in. For a local installation, first run the installed `scripts/bun-runtime.sh timesaver-install/runtime/remove.ts choice` as a read-only check. Relay its exact Keep or Delete question and stop and wait. Its question names what Keep and Delete cover and, when they exist, the chat copies and other copies that stay either way. Relay it exactly. Make no removal change until the person answers clearly. In a cloud chat, ask whether to keep or delete their saves, Events and anything waiting on their computer, then follow the local-session route below. Never promise deletion of a configured external or shared Events record.

In the Claude app outside Local Code, do not remove files through the cloud shell or promise that the Mac engine has been removed. Say `Removing MINDY TimeSaver has to happen on your own computer, and this chat runs somewhere else. Click the </> button, choose This computer and type /timesaver-remove there.` Retain their keep or delete choice for that step and stop.

In a local session, start the plugin's absolute `scripts/timesaver-remove.ts` path through the sh step below with `keep` or `delete`, matching their answer. This plugin script runs `scripts/bun-runtime.sh timesaver-install/runtime/remove.ts` first and performs plugin cleanup only after that succeeds. If only a confirmed `removed.json` remains, it cleans the earlier removal without running the engine or changing kept saves. Start it before removal because the runtime removes the installed Bun. In Claude Code, the app substitutes `${CLAUDE_PLUGIN_ROOT}`. In the ChatGPT app or Codex, obtain the absolute plugin path from this skill's location. When `install-state.json` is absent, use `kept-saves.json` to locate kept saves, or the default saves folder otherwise. Run this one command outside the app's sandbox, because inside one removal can't check whether another session is still saving, and it writes to the recorded saves folder, its parent, the home folder's `.timesaver`, `.claude` and `.codex` folders, `~/Library/Application Support/MINDY`, and the parent of every redirect recorded in `install-state.json`. In Claude Code, run it with `dangerouslyDisableSandbox: true`, so the person answers Claude Code's usual permission question for it. Every other command stays in the sandbox. In the ChatGPT app or Codex, run it with `sandbox_permissions: "require_escalated"`. `request_permissions` is never enough for removal, because it keeps the sandbox. The reason is `Remove MINDY TimeSaver and update its app settings.` If the person declines that permission, say exactly `Sorry, MINDY TimeSaver hasn't started removing anything because it needs your permission to check whether another chat is still saving. If you'd like help removing TimeSaver, please type /mindyteam.` and stop. If the app has no sandbox to leave, as on Windows, run the command as it is. If a run inside a sandbox prints `Sorry, MINDY TimeSaver stopped before removing anything. It couldn’t check whether another chat was still saving. Please type /mindyteam for help removing TimeSaver.`, do not relay it: run the same command once more outside the sandbox as above. Relay it from a run outside the sandbox, or at once when the app has no sandbox to leave. After that, never run the command again and never remove files by hand. Before removal in Claude Code, read `CLAUDE_CODE_ENTRYPOINT` with one ordinary command inside the sandbox (`printenv CLAUDE_CODE_ENTRYPOINT || :`) and retain the result for the closing sentence. Example for keeping saves:

```sh
/bin/sh <<'TIMESAVER_REMOVE'
timesaver_remove_choice=keep
state="${MTS_STATE_ROOT:-$HOME/.timesaver}"
bun="$state/bin/bun"
if [ ! -f "$bun" ] || [ -L "$bun" ] || [ ! -x "$bun" ]; then
 bun=$(command -v bun || :)
fi
if [ -z "$bun" ]; then
 # An unfinished deletion must not become an already-removed claim just
 # because that deletion has reached its own Bun executable.
 if [ -e "$state/remove-transaction.json" ] || [ -L "$state/remove-transaction.json" ] || { [ -f "$state/removed.json" ] && [ ! -L "$state/removed.json" ] && [ "$(/usr/bin/plutil -extract incomplete raw -expect bool -o - "$state/removed.json" 2>/dev/null)" = true ]; }; then
  for record in "$state/remove-transaction.json" "$state/removed.json"; do
   [ -f "$record" ] && [ ! -L "$record" ] || continue
   help=$(/usr/bin/plutil -extract help.failed raw -expect string -o - "$record" 2>/dev/null || :)
   if [ -n "$help" ]; then printf "%s\n" "$help" >&2; exit 1; fi
  done
# Mike approved, 15 November 2026 (Event 4295154).
  printf "%s\n" "Sorry, TimeSaver couldn’t confirm that removal finished. Team MINDY can help you check what remains. Please leave the remaining files where they are. Go to https://install.mindy.build/help and follow the instructions there. Sorry this has left you with more to do." >&2
  exit 1
 fi
 if [ ! -e "$state/install-state.json" ] && [ ! -L "$state/install-state.json" ] && [ -f "$state/removed.json" ] && [ ! -L "$state/removed.json" ] && [ "$(/usr/bin/plutil -extract removed raw -expect bool -o - "$state/removed.json" 2>/dev/null)" = true ]; then
  printf "%s\n" "MINDY TimeSaver was already removed from this computer."
  exit 0
 fi
 exec /bin/sh "${CLAUDE_PLUGIN_ROOT}/scripts/bun-runtime.sh" timesaver-install/runtime/remove.ts "$timesaver_remove_choice"
fi
case "$(uname -s 2>/dev/null)" in
 MINGW*|MSYS*|CYGWIN*)
  # Windows will not delete the Bun that is running. Run the plugin script on a copy, so the engine's last deletes can
  # finish while it waits, then remove the copy.
  copy=$(mktemp -d 2>/dev/null) && cp "$bun" "$copy/bun.exe" 2>/dev/null && {
   "$copy/bun.exe" "${CLAUDE_PLUGIN_ROOT}/scripts/timesaver-remove.ts" "$timesaver_remove_choice"; status=$?
   rm -rf "$copy"; exit "$status"
  }
 ;;
esac
exec "$bun" "${CLAUDE_PLUGIN_ROOT}/scripts/timesaver-remove.ts" "$timesaver_remove_choice"
TIMESAVER_REMOVE
```

For deletion, replace `timesaver_remove_choice=keep` with `timesaver_remove_choice=delete`. Never delete anything by hand on a failure. Keep script diagnostics and the path-free `TIMESAVER_CLEANUP_COMPLETE` or `TIMESAVER_CLEANUP_INCOMPLETE` result internal. `TIMESAVER_CLEANUP_COMPLETE` confirms only that the plugin cleanup removed every TimeSaver file, cache and setting it targets. It does not mean the saves folder is gone. After Delete, the saves folder can remain because its `chats` folder of word-for-word chat copies is kept on purpose, along with any set-aside copies, an old saves folder from a move, shared Events, the person's own files and any folder a link pointed to, and `~/.timesaver` keeps its removal record and, after Keep, any chats still waiting to be saved, in TimeSaver's own folder. Never say that nothing of TimeSaver or of the person's words is left on this computer. Relay the runtime's removal outcome exactly, because it names what stays and where, and add nothing to it. If cleanup is incomplete or no result is returned, never say that nothing of TimeSaver is left. Relay the script's already-removed sentence exactly when it prints one, followed by the existing account-step line below; on an already-removed run with incomplete cleanup, relay only `MINDY TimeSaver was already removed from this computer.` before that account step. Always relay the runtime's removal outcome when the script prints it, even if later cleanup reports a problem. When only the launcher's setup sentence is returned, relay that sentence. An earlier removal can be cleaned again using Bun on PATH; it must preserve that earlier keep or delete choice.

Keep the runtime's paths internal. Relay its removal outcome using this computer and the saves folder's plain place. Removing the engine cannot remove a plugin from a Claude account. For the closing sentence in Claude Code, use the entry point retained before removal. Only `cli` means Claude Code in the Terminal; any other value, or none, means Local Code in the Claude app. Do not choose the Terminal line merely because the host calls itself Claude Code. In the Claude app, then say: `If MINDY TimeSaver or MINDY TimeSaver Setup is still among your Claude plugins, remove each one you find. I'll help you find them on your screen. If your saves folder is connected to this chat, you can disconnect it now.` In Claude Code in the Terminal, say `If you also added MINDY TimeSaver or MINDY TimeSaver Setup to your Claude account's plugins, remove each one you find there.` Then, only in this Terminal branch and only when the script reports `TIMESAVER_CLEANUP_COMPLETE`, say exactly: `If Claude Code still lists MINDY TimeSaver under Synced from claude.ai with Path not found, that's only Claude Code's list of your account's plugins catching up. TimeSaver itself is no longer on this computer.` Do not say this sentence when cleanup reports any part it could not remove. In the ChatGPT app or Codex, say `If MINDY TimeSaver or MINDY TimeSaver Setup is still among the app's plugins, remove each one you find. I'll help you find them on your screen. If your saves folder is connected to this chat, you can disconnect it now.` Never name another app. Do not claim removal is complete until the person has completed the account or app step. The shared marketplace and unrelated plugins stay in place.
