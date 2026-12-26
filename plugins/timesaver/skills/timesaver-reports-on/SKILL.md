---
name: timesaver-reports-on
description: Use /timesaver-reports-on to allow MINDy TimeSaver bug reports while saving is on.
---

In the ChatGPT app and Codex, TimeSaver's commands start with `$` in place of `/`. There, every TimeSaver command you show the person starts with `$`, such as `$mindyend` or `$install-mts`, including inside sentences you are told to say exactly and messages you relay. In Claude, keep `/`. A sentence that tells the person what to type in a named app keeps that app's form, such as `type /install-mts in Claude`.

<!-- windows-powershell:start -->
### PowerShell on Windows (Windows PowerShell or pwsh)

Skip this block unless your commands run through PowerShell on the local Windows computer in Codex or the ChatGPT app, using either Windows PowerShell or pwsh.

Use the existing workflow, permissions and replies below. For each engine step, use the matching JSON request here in place of its shell command. Use the resolved host path of this active `SKILL.md` from the skill context, expanding the locator if needed. Go up two directories from the folder containing that file to find the plugin. Use that path even if another version is on disk. Put it in a single-quoted PowerShell string, doubling any straight or curly single quote in the path.

Run this PowerShell form with `login: false` where the tool offers it. Replace the entire placeholder line with one JSON request on one line. Substitute each placeholder as a JSON string value, escaping quotes, backslashes and line endings as JSON. Keep the JSON in the literal here-string and each delimiter on its own line. If the tool returns a running process, wait for that process to finish before using its output. If the launcher stops with a home, setup or update message, relay that message under this skill's existing refusal or failure rules and stop.

```text
$plugin = '<absolute plugin folder>'
$request = @'
<one JSON request below>
'@
exit ([int](& ([ScriptBlock]::Create([IO.File]::ReadAllText([IO.Path]::Combine($plugin, 'hooks\codex-windows.ps1')))) 'Command' $request $plugin))
```

If the existing permission step needs the local paths, use PowerShell or the host's file tools to read them. Home is `$env:HOME` when set, otherwise `$env:USERPROFILE`. State is `$env:MTS_STATE_ROOT` when set, otherwise `.timesaver` under `$env:USERPROFILE`. The saves folder is `$env:MTS_CONTENT_ROOT` when set, otherwise the `contentRoot` in the state's `install-state.json` (a readable record without a string `contentRoot` uses `timesaver` under home). Use literal paths and the existing permission reasons, scope and replies with these folders.

Run the setting command after following the existing permissions below. Relay the result under the existing rules.

```json
{"args":["timesaver-install/runtime/privacy.ts","reports-on"]}
```

<!-- windows-powershell:end -->

Use commas, colons or full stops in every reply to the person. Never use an em dash, including in lists and save confirmations.

In the Claude app outside Local Code, say `This chat never sends bug reports by itself, so there's nothing to switch here.` and stop without running a local command.

In Claude Code, run the commands below as written: the app replaces `${CLAUDE_PLUGIN_ROOT}` in this skill's text with the installed plugin's absolute path before you see it. It is not a Bash environment variable. In the ChatGPT app and Codex, replace `${CLAUDE_PLUGIN_ROOT}` in each command with the absolute plugin path obtained by moving up two directories from the folder containing this `SKILL.md` supplied by the app. Run that quoted absolute command directly, without setting a shell variable or changing folders.

Permission reason: `Change your MINDy TimeSaver bug reports setting on this computer.`

In the ChatGPT app and Codex with workspace file restrictions, request write permission before the first engine command, never after a blocked attempt. Read the full home path with `printf '%s\n' "$HOME"` and the current saves path with `(cd "$HOME/.timesaver" && "$HOME/.timesaver/bin/bun" -e 'process.stdout.write((await Bun.file(process.argv[1]).json()).contentRoot)' "$HOME/.timesaver/install-state.json")`. If `request_permissions` is available, request only `{"file_system":{"write":["<home>/.timesaver"]}}`. The saves path is read only; this command writes only the local reports setting and its lock and temporary file. Use the Permission reason above as the request reason. After approval, run the engine command normally in the same turn. If the tool is unavailable, run the first engine command with `sandbox_permissions: "require_escalated"` and that same justification. When file access is already unrestricted, run normally without another request. Never request network access for changing this setting. A declined permission is not an engine failure: do not report a bug or claim success. Say exactly: `No problem, nothing has been changed, so your bug reports setting is still just as it was. Whenever you'd like to switch bug reports on, simply type $timesaver-reports-on again and allow it when asked.` Then stop.

Run:

```sh
"${CLAUDE_PLUGIN_ROOT}/scripts/bun-runtime.sh" timesaver-install/runtime/privacy.ts reports-on
```

Relay the result exactly. If the result has a line that is only `MTS_SAVE_REFUSED`, leave that line out and relay every other line exactly. This changes the setting for both apps and every folder. Nothing already saved is deleted. Do not read or save the session as part of this command.
