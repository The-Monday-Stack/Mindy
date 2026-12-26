---
name: timesaver-remove
description: Use /timesaver-remove to remove MINDy TimeSaver and choose whether to keep your saved sessions.
user-invocable: true
---

In the ChatGPT app and Codex, TimeSaver's commands start with `$` in place of `/`. There, every TimeSaver command you show the person starts with `$`, such as `$mindyend` or `$install-mts`, including inside sentences you are told to say exactly and messages you relay. In Claude, keep `/`. A sentence that tells the person what to type in a named app keeps that app's form, such as `type /install-mts in Claude`.

<!-- windows-powershell:start -->
### PowerShell on Windows (Windows PowerShell or pwsh)

Skip this block unless your commands run through PowerShell on the local Windows computer in Codex or the ChatGPT app, using either Windows PowerShell or pwsh.

Use the existing removal workflow, permissions and replies below. Use these PowerShell requests in place of both shell steps. Set the tool's working directory outside the TimeSaver state, plugin and saves trees for both steps, including on a retry. Use the home folder if it is outside those trees.

If the launcher says it stopped before removing anything, relay the sentence exactly and stop, except for the process-list refusal with its existing retry rule below.

Use the resolved host path of this active `SKILL.md` from the skill context, expanding the locator if needed. Go up two directories from the folder containing that file to find the plugin. Use that path even if another version is on disk. Put it in a single-quoted PowerShell string, doubling any straight or curly single quote in the path.

Run this form with `login: false` where the tool offers it. Replace the placeholder line with one JSON request on one line. Use JSON string escaping for quotes and backslashes. Keep the JSON in the literal here-string with each delimiter on its own line. If the tool returns a running process, wait for that process to finish before using its output.

```text
$plugin = '<absolute plugin folder>'
$request = @'
<one JSON request below>
'@
exit ([int](& ([ScriptBlock]::Create([IO.File]::ReadAllText([IO.Path]::Combine($plugin, 'hooks\codex-windows.ps1')))) 'Command' $request $plugin))
```

First use this read-only choice request. Relay the exact Keep or Delete question, then stop and wait for a clear answer. If it returns a setup message, an unfinished-removal message or the already-removed sentence instead, follow the existing rules below for that outcome and stop.

```json
{"args":["timesaver-install/runtime/remove.ts","choice"]}
```

Only after the person chooses and the existing permission rules allow the run, change `'Command'` to `'Remove'` in the PowerShell form and use the corresponding request below. Use Remove mode for the existing one retry if the process-list refusal requires it. The launcher waits in the foreground for cleanup. Follow Final reply after removal below, including the ChatGPT app or Codex closing sentence where called for.

```text
exit ([int](& ([ScriptBlock]::Create([IO.File]::ReadAllText([IO.Path]::Combine($plugin, 'hooks\codex-windows.ps1')))) 'Remove' $request $plugin))
```

```json
{"args":["keep"]}
```

```json
{"args":["delete"]}
```

An interrupted, incomplete, linked or unreadable removal record cannot confirm removal. Relay the recorded help or existing refusal the launcher prints. When only a confirmed previous removal remains, the launcher may use a native Bun already on PATH for a confirmed cleanup retry. It preserves the previous Keep or Delete choice. If no native Bun is available, relay the already-removed sentence without claiming cleanup.

<!-- windows-powershell:end -->

Never use an em dash. Name no app the person is not in. For a local installation, first run the installed `scripts/bun-runtime.sh timesaver-install/runtime/remove.ts choice` as a read-only check. Relay its exact Keep or Delete question and stop and wait. Its question names what Keep and Delete cover and, when they exist, the chat copies and other copies that stay either way. Relay it exactly. Make no removal change until the person answers clearly. In a cloud chat, ask whether to keep or delete their saves, Events and anything waiting on their computer, then follow the local-session route below. Never promise deletion of a configured external or shared Events record.

In the Claude app outside Local Code, do not remove files through the cloud shell or promise that the computer engine has been removed. Say `Removing MINDy TimeSaver has to happen on your own computer, and this chat runs somewhere else. Click the </> button, choose Local (older versions say This computer) and type /timesaver-remove there.` Retain their keep or delete choice for that step and stop.

In a local session, start the plugin's absolute `scripts/timesaver-remove.ts` path through the sh step below with `keep` or `delete`, matching their answer. This plugin script runs `scripts/bun-runtime.sh timesaver-install/runtime/remove.ts` first and performs plugin cleanup only after that succeeds. If only a confirmed `removed.json` remains, it cleans the earlier removal without running the engine or changing kept saves. Start it before removal because the runtime removes the installed Bun. In Claude Code, the app substitutes `${CLAUDE_PLUGIN_ROOT}`. In the ChatGPT app or Codex, obtain the absolute plugin path from this skill's location. When `install-state.json` is absent, use `kept-saves.json` to locate kept saves, or the default saves folder otherwise. Run this one command outside the app's sandbox, because inside one removal can't check whether another session is still saving, and it writes to the recorded saves folder, its parent, the home folder's `.timesaver`, `.claude` and `.codex` folders, `~/Library/Application Support/MINDY`, and the parent of every redirect recorded in `install-state.json`. In Claude Code, run it with `dangerouslyDisableSandbox: true`, so the person answers Claude Code's usual permission question for it. Every other command stays in the sandbox. In the ChatGPT app or Codex, run it with `sandbox_permissions: "require_escalated"`. `request_permissions` is never enough for removal, because it keeps the sandbox. The reason is `Remove MINDy TimeSaver and update its app settings.` If the person declines that permission, say exactly `Sorry, MINDy TimeSaver hasn't started removing anything because it needs your permission to check whether another chat is still saving. If you'd like help removing TimeSaver, please type /mindyteam.` and stop. If the app has no sandbox to leave, as on Windows, run the command as it is. If a run inside a sandbox prints `Sorry, MINDy TimeSaver stopped before removing anything. It couldn’t check whether another chat was still saving. Please type /mindyteam for help removing TimeSaver.`, do not relay it: run the same command once more outside the sandbox as above. In the ChatGPT app and Codex the printed line has `$mindyteam` in place of `/mindyteam`, and it is still the same line. Relay it from a run outside the sandbox, or at once when the app has no sandbox to leave. After that, never run the command again and never remove files by hand. Before removal in Claude Code, read `CLAUDE_CODE_ENTRYPOINT` with one ordinary command inside the sandbox (`printenv CLAUDE_CODE_ENTRYPOINT || :`) and retain the result for the closing sentence. Example for keeping saves:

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
 removed="$state/removed.json"
 incomplete=
 if [ -f "$removed" ] && [ ! -L "$removed" ]; then
  incomplete=$(/usr/bin/plutil -extract incomplete raw -expect bool -o - "$removed" 2>/dev/null || :)
 fi
 if [ -e "$state/remove-transaction.json" ] || [ -L "$state/remove-transaction.json" ] || [ "$incomplete" = true ]; then
  for record in "$state/remove-transaction.json" "$state/removed.json"; do
   [ -f "$record" ] && [ ! -L "$record" ] || continue
   [ "$record" != "$removed" ] || [ "$incomplete" = true ] ||
    [ "$(/usr/bin/plutil -extract removed raw -expect bool -o - "$removed" 2>/dev/null)" = false ] || continue
   help=$(/usr/bin/plutil -extract help.failed raw -expect string -o - "$record" 2>/dev/null || :)
   if [ -n "$help" ]; then printf "%s\n" "$help" >&2; exit 1; fi
  done
# Mike approved, 15 November 2026 (Event 4295154).
  printf "%s\n" "Sorry, TimeSaver couldn’t confirm that removal finished. Team MINDy can help you check what remains. Please leave the remaining files where they are. Go to https://install.mindy.build/help and follow the instructions there. Sorry this has left you with more to do." >&2
  exit 1
 fi
 if [ ! -e "$state/install-state.json" ] && [ ! -L "$state/install-state.json" ] && [ -f "$state/removed.json" ] && [ ! -L "$state/removed.json" ] && [ "$(/usr/bin/plutil -extract removed raw -expect bool -o - "$state/removed.json" 2>/dev/null)" = true ]; then
  printf "%s\n" "MINDy TimeSaver was already removed from this computer."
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

For deletion, replace `timesaver_remove_choice=keep` with `timesaver_remove_choice=delete`. Never delete anything by hand on a failure. Keep script diagnostics and the path-free `TIMESAVER_CLEANUP_COMPLETE` or `TIMESAVER_CLEANUP_INCOMPLETE` result internal. `TIMESAVER_CLEANUP_COMPLETE` confirms only that the plugin cleanup removed every TimeSaver file, cache and setting it targets. It does not mean the saves folder is gone. After Delete, the saves folder can remain because its `chats` folder of word-for-word chat copies is kept on purpose, along with any set-aside copies, an old saves folder from a move, shared Events, the person's own files and any folder a link pointed to, and `~/.timesaver` keeps its removal record and, after Keep, any chats still waiting to be saved, in TimeSaver's own folder. Never say that nothing of TimeSaver or of the person's words is left on this computer. If cleanup is incomplete or no result is returned, never say that nothing of TimeSaver is left. Relay the script's already-removed sentence exactly when it prints one, followed by the existing account-step line below; on an already-removed run with incomplete cleanup, relay only `MINDy TimeSaver was already removed from this computer.` before that account step. When only the launcher's setup sentence is returned, relay that sentence. An earlier removal can be cleaned again using Bun on PATH; it must preserve that earlier keep or delete choice.

### Final reply after removal

After a Remove exits 0, never run Remove again in this chat, even if the output looks empty or incomplete. Do not look for the plugin launcher again. The only immediate retry is the specific nonzero process-list refusal handled above.

When the runtime prints a Keep or Delete outcome, the complete outcome is the first paragraph of your final reply. Copy it from the command output word for word, from its first sentence through its last. Use the whole outcome even if later cleanup reports a problem. Keep the runtime's diagnostic paths and cleanup markers internal.

If the outcome is absent or appears cut off, read just `removed.json` with an ordinary read-only command. Use the same state folder as the launcher: `MTS_STATE_ROOT` when set, otherwise `$env:USERPROFILE\.timesaver` in Windows PowerShell or `$HOME/.timesaver` on the Mac. On a record with `removed: true` and `incomplete: false`, copy the entire `outcome` string word for word as the first paragraph, then add the applicable closing words. A completed record without an outcome also confirms removal. Never relay `help.failed` or `help.cleanup` from `removed.json` unless it explicitly has `removed: false` or `incomplete: true`. Never infer that removal failed from missing output.

For Delete, check that your first paragraph matches the printed outcome before sending it. If the outcome names an old saves folder, include the exact sentences that tell the person where it is, that their word-for-word chat copies are still there, and which folder or folders they can delete.

Then add only the applicable closing words below, in a separate paragraph.

Removing the engine cannot remove a plugin from a Claude account. For the closing sentence in Claude Code, use the entry point retained before removal. Only `cli` means Claude Code in the Terminal; any other value, or none, means Local Code in the Claude app. Do not choose the Terminal line merely because the host calls itself Claude Code. In the Claude app, then say: `If MINDy TimeSaver or MINDy TimeSaver Setup is still among your Claude plugins, remove each one you find. I'll help you find them on your screen. If your saves folder is connected to this chat, you can disconnect it now.` In Claude Code in the Terminal, say `If you also added MINDy TimeSaver or MINDy TimeSaver Setup to your Claude account's plugins, remove each one you find there.` Then, only in this Terminal branch and only when the script reports `TIMESAVER_CLEANUP_COMPLETE`, say exactly: `If Claude Code still lists MINDy TimeSaver under Synced from claude.ai with Path not found, that's only Claude Code's list of your account's plugins catching up. TimeSaver itself is no longer on this computer.` Do not say this sentence when cleanup reports any part it could not remove. In the ChatGPT app or Codex, say `If MINDy TimeSaver or MINDy TimeSaver Setup is still among the app's plugins, remove each one you find. I'll help you find them on your screen. If your saves folder is connected to this chat, you can disconnect it now.` Never name another app. Do not claim removal is complete until the person has completed the account or app step. The shared marketplace and unrelated plugins stay in place.
