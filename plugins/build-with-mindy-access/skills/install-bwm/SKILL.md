---
name: install-bwm
description: Use /install-bwm to set up Build With MINDy with your access code.
user-invocable: true
---

In the ChatGPT app and Codex, a person sees MINDy's skills by typing $, not /. So in those apps, every one of MINDy's commands that you show the person (my, each command starting with my, mindysetup, bwmteam, chatpath and install-bwm) starts with $ in place of /, including inside a sentence you are told to say exactly: /my becomes $my and /bwmteam becomes $bwmteam. A command in a sentence about a named app follows that app, so "Open Claude Code, type /install-bwm" keeps /. A slash inside a file path or web address is not a command and stays. In Claude Code and the Claude app, keep / as written.
In those apps this holds for install-mts too.

Keep routine checks and successful writes silent. Never announce a skill name, markers, registration, settings checks or your working notes. Use a short member-facing tool description instead of the command text. Send each fixed question or confirmation once, verbatim, in its own message when specified. Do not paraphrase it or join it to the next question.

AI-facing triggers: /install-bwm, install MINDy, set up MINDy, or my MINDy access code. Invoke this skill with no arguments. Never put a person's code in the Skill tool arguments, shell command, tool input, permission reason, description, running line or reply. It stays in their own chat message; the setup script reads it there.

In the Claude app outside a Local Code session, do not run setup or ask for an access code. Say exactly: `Install has to run on your own computer, and this chat runs somewhere else, so it can't happen here. Click the </> button and choose Local (older versions say This computer), then type /install-bwm with your access code there.` If their message contained an access code, add exactly: `Your access code is now in this chat. Keep it private, and use it in the new session on this computer.` Then stop.

On Windows, invoke Git for Windows' own Bash executable by absolute path, then the same absolute setup script. The Windows Subsystem for Linux Bash cannot run this setup. If Git Bash is unavailable, say: `Sorry, setup needs Git on this PC, so nothing was installed. Send: **Please install Git for Windows for me.** Three boxes come up, one after another, asking **Allow Claude to run this command?**. On each one, click **Always allow** (it can be under the small arrow beside **Allow once**). Then quit your app fully, open it again and type /install-bwm again.` In Codex, give the same sentence without the words in brackets, replacing **Allow Claude to run this command?** and **Always allow** with the approval prompt and button label Codex shows. Run the script first with `--preflight --app <current app>`, without the access code. This reads the native profile, TimeSaver registration and installed release. Hide its markers, relay its member lines and apply the same install, update, repair and add-app choices below. For the chosen Windows setup run, use the same code-free command and approvals below, with Git Bash. The Windows script reads only the current chat for a typed code, or Windows Credential Manager for a chosen action when the chat has no code. Relay its member lines exactly. When setup stops, end the flow after relaying its stop lines. Give the new-session instruction only when setup prints it.

In the ChatGPT app and Codex on Windows, commands run in PowerShell, and Git Bash cannot start inside Codex's sandbox. There, use only the three commands in this part, in this order, in place of every other command in this skill. Run each one on its own and exactly as written: MINDy's safety check stops them when anything is added or joined. First, find Git for Windows' own Bash executable, as one ordinary command inside the sandbox:

```powershell
$bash = @(
  $env:ProgramFiles + '\Git';
  [Environment]::GetEnvironmentVariable('ProgramFiles(x86)') + '\Git';
  [Environment]::GetFolderPath('UserProfile') + '\AppData\Local\Programs\Git';
  (Get-ItemProperty -LiteralPath 'HKCU:\Software\GitForWindows', 'HKLM:\SOFTWARE\GitForWindows', 'HKLM:\SOFTWARE\WOW6432Node\GitForWindows' -ErrorAction SilentlyContinue).InstallPath;
  Get-Command git.exe -CommandType Application -All -ErrorAction SilentlyContinue | ForEach-Object { $_.Source + '\..\..'; $_.Source + '\..\..\..' }
) | ForEach-Object { $_ + '\bin\bash.exe' } | Where-Object { $_ -like '?:\*' -and $_ -notlike '*\WindowsApps\*' -and [IO.File]::Exists($_) } | Select-Object -First 1;
if ($bash) { [IO.Path]::GetFullPath($bash) } else { 'BWM_GIT_MISSING' }
```

`BWM_GIT_MISSING` means that Git is not on this PC: only then give the Git sentence above in its Codex form, and stop. Any other answer is the full path of Bash. Keep it for the setup command, never show it, and never look for Git again. Second, run the preflight as one ordinary command inside the sandbox, with Windows PowerShell itself. Replace `<plugin folder>` with the plugin folder, two levels above the `install-bwm` skill folder: this file's own path without `\skills\install-bwm\SKILL.md`. Double any `'` in it:

```powershell
& 'C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe' -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File '<plugin folder>\scripts\mindy-setup-windows.ps1' --preflight --app codex
```

Use its output exactly as the preflight's above. If it stops and prints no `BWM_` marker, run the same command once more with `sandbox_permissions: "require_escalated"` before you show the person anything, and if that runs, use its output instead.

Third, the setup command. It waits until the person has chosen an update, a repair or adding MINDy to an app, or, for a new install, has given their code, as said below for each marker. Then say the step's allow-it-this-once sentence from the list below and run it once with `sandbox_permissions: "require_escalated"`, even when the `request_permissions` tool is offered to you. When Codex is set to never ask or to full access, leave out both the sentence and `sandbox_permissions`. The one-line justification is `Install Build With MINDy in your home folder and add it to your apps.` for a new install or for adding MINDy to another app, `Check for a Build With MINDy update and save it in your home folder.` for a chosen update, and `Check for an update and repair the MINDy files in your home folder.` for a chosen repair. Replace `<bash>` with the path from the first command and `<plugin folder>` as before, doubling any `'` in either, and `<step>` with `update`, `repair` or `add-app`. For a new install, leave out `--chosen-action <step>`:

```powershell
& '<bash>' '<plugin folder>\scripts\mindy-setup.sh' --code-from-chat --app codex --session-id "$env:CODEX_THREAD_ID" --chosen-action <step>
```

`mindy-setup-windows.ps1` is for the preflight only, never for the setup run. Setup can take several minutes. Give its command `yield_time_ms: 30000`. If that returns a running session, wait for it with `write_stdin` with `chars: ""` and `yield_time_ms: 300000`, and repeat that same wait until setup exits. Such a wait asks the person nothing and is not another setup run. Never end your turn or tell the person how setup went while it still runs. If the app rejects the setup command itself, go by **When the app's reviewer rejects setup** below. If the answer holds nothing but Git Bash's own error, go by **When setup couldn't start on a PC** below. Skip the early check that comes next, its command and its file reads. Go on from the paragraph after it that says what to do for each marker.

Before asking for a code, mentioning Manual, requesting permission or running any setup script, use ordinary file tools to read the records described below, or run this read-only command inside the sandbox. Replace `<current app>` with `claude-code` in either Claude Code host or `codex` in either Codex host. Replace `<current host>` with `claude-local`, `claude-terminal`, `chatgpt` or `codex` according to the app the person is using. Identify the ChatGPT app from the actual window or `CODEX_INTERNAL_ORIGINATOR_OVERRIDE` containing `ChatGPT`; the word Codex alone does not prove the ChatGPT app. A Codex-marked host can still be the ChatGPT app, as on the laptop test. When the host is unknown or only marked Codex, retain the complete conditional ChatGPT block below; do not drop it because the host was not positively identified. These literal names carry no code. Never run the setup script to do this check.

```sh
case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) printf '%s\n' BWM_WINDOWS_PREFLIGHT; exit 0 ;; esac
bwm_app='<current app>'
bwm_host='<current host>'
bwm_root="$HOME/mindy"
bwm_read() { /usr/bin/plutil -extract "$2" "$3" -o - "$1" 2>/dev/null; }
bwm_capture=false
for bwm_file in "$HOME/Library/Application Support/MINDY/memories/"*.json; do
 if [ -f "$bwm_file" ] && [ ! -L "$bwm_file" ] && [ "$(bwm_read "$bwm_file" role raw)" = capture ]; then bwm_capture=true; break; fi
done
if [ "$bwm_capture" = false ]; then
 printf '%s\n' BWM_TIMESAVER_FIRST
 if [ "$bwm_app" = codex ]; then printf '%s\n' 'Install MINDy TimeSaver first. Add MINDy TimeSaver where you add plugins, and type $install-mts. When it has finished, type $install-bwm with your Build With MINDy code again.'
 else printf '%s\n' 'Install MINDy TimeSaver first. Add MINDy TimeSaver where you add plugins, and type /install-mts. When it has finished, type /install-bwm with your Build With MINDy code again.'; fi
 exit 0
fi
bwm_active="$bwm_root/.mindy/release-selection/active-release.json"
bwm_version=
if [ -f "$bwm_active" ] && [ ! -L "$bwm_active" ]; then bwm_version=$(bwm_read "$bwm_active" version raw); fi
if [ -z "$bwm_version" ]; then
 printf '%s\n' BWM_INSTALL_READY
 exit 0
fi
bwm_apps=$(bwm_read "$bwm_active" harnesses json)
# A release from before the app list was recorded was set up in both apps.
if [ -z "$bwm_apps" ] || [ "$(bwm_read "$bwm_active" harnesses raw)" = 0 ] || printf '%s' "$bwm_apps" | grep -q "\"$bwm_app\""; then
 bwm_check="MINDy's safety check works in the ChatGPT app only after you switch it on, and each update switches it off again. To switch it on, click your account name at the bottom left of the app, then Settings. Type hook in the search box and click Hooks. If Build With MINDy says \"need review\", click it, then Trust all. The app warns that hooks may be unsafe. The ones listed there are MINDy's own."
 # A version with this file brings hooks that stay on, and these reads can't tell whether the person has switched them on.
 if [ -f "$(bwm_read "$bwm_active" materializedReleaseDir raw)/components/mindy-engine/mindy-install/codex-hooks-lay.ts" ]; then
  bwm_check=
 fi
 printf '%s\n' BWM_ALREADY_INSTALLED 'MINDy is already installed.' 'Would you like us to check for an update, repair MINDy, or add it to another app?'
 case "$bwm_host" in
  chatgpt) printf '%s\n' ${bwm_check:+"$bwm_check"} 'Click Plugins in the sidebar, then click the round-arrows button beside Search plugins. Next, look at the top left of the app: if it says ChatGPT, click it and choose Codex. Then click New chat and type $mindysetup' ;;
  claude-local|claude-terminal) ;;
  codex) printf '%s\n' 'If you are in the ChatGPT app:' ${bwm_check:+"$bwm_check"} 'Click Plugins in the sidebar, then click the round-arrows button beside Search plugins. Next, look at the top left of the app: if it says ChatGPT, click it and choose Codex. Then click New chat and type $mindysetup' 'In other apps, start a new chat and type $mindysetup' ;;
  *) printf '%s\n' 'If you are in the ChatGPT app:' ${bwm_check:+"$bwm_check"} 'Click Plugins in the sidebar, then click the round-arrows button beside Search plugins. Next, look at the top left of the app: if it says ChatGPT, click it and choose Codex. Then click New chat and type $mindysetup' 'In other apps, start a new chat and type /mindysetup' ;;
 esac
else
 printf '%s\n' BWM_ADD_APP 'MINDy is installed on this computer, but it has not been added to this app yet. Would you like us to add it now?'
fi
```

These reads check the regular JSON files in `<home>/Library/Application Support/MINDY/memories` for top-level `role: capture`, and the active release receipt's `version` and `harnesses` in `<home>/mindy`, the one folder setup installs, updates, repairs and adds apps in. A missing app list is the older receipt for both apps. The receipt's `materializedReleaseDir` is the installed version's folder: when it holds `components/mindy-engine/mindy-install/codex-hooks-lay.ts`, say no safety-check sentence at all after these reads, otherwise the one in the command. File tools must apply these same tests. They read local files only: no writes, internet, plugin execution or permission request. `plutil -extract ... -o -` prints the extracted value and does not change its file. Hide the BWM markers and paths, and relay the other output lines exactly.

For `BWM_WINDOWS_PREFLIGHT`, follow the Windows instructions above. For `BWM_TIMESAVER_FIRST`, stop, with or without a code. For `BWM_ALREADY_INSTALLED` in either Claude host, stop after the offer and wait for the person's answer. If they decline and want to start using MINDy, give the Claude next-step line below. In Codex hosts, stop after giving every line after the offer, in order, even when the person does not choose an update: in the ChatGPT app that is the safety-check sentence, when these reads give one, and then the next-step line. For an unknown or Codex-marked host, give the complete conditional ChatGPT block, with that sentence only when these reads give one, and the other-app next step instead. Do not compare with the latest release here: the update offer is how someone on an older release chooses that check. For `BWM_ADD_APP`, wait for the person to choose adding this app. No permission request or setup call before that choice.

Only a new install (`BWM_INSTALL_READY`), or a separate update, repair or add-app step the person has chosen, continues below. On the chosen step append `--chosen-action update`, `--chosen-action repair` or `--chosen-action add-app` to the command. A code in the original install request is never itself a choice to update or repair.

Before a new install, check whether the person gave a code in this chat. If not, say exactly: `This needs your MINDy access code, which came in the message with your install steps. Type /install-bwm, a space and your code, all on one line.` Then stop before requesting permission. In the ChatGPT app and Codex, that sentence is: `This needs your MINDy access code, which came in the message with your install steps. Type $install-bwm, a space and your code, all on one line.`

Before a chosen update, repair or add-app step, use the setup command below and run the step even when the person gave no code. The setup script uses a code they gave in this chat first, otherwise the code saved on this Mac (Keychain, then the private file). If neither can be read, relay exactly: `This needs your MINDy access code, which came in the message with your install steps. Type your code on its own and send it.` Then stop. When their next message is the code on its own, rerun the setup command for the step they already chose. Do not run the early reads again or ask them to choose again. The setup script reads a message that is only the code.

If the server says this is not a MINDy access code, relay only the script's refusal. For a code the person gave in this chat, it is: `Sorry, setup couldn’t use that code. It looks like a MINDy TimeSaver code, and the two products use different codes. Nothing was installed. Type /install-bwm with your Build With MINDy access code, please.` For a saved code, it is: `Sorry, the saved access code couldn’t install Build With MINDy. Nothing was installed. If you have a newer Build With MINDy code, please type /install-bwm with it. Otherwise, message the BWM group for help.` Do not guess that it is a test code or repeat any part of it. A malformed code still uses the copy-in-full reply below.

A code is a membership number of 3 to 32 letters, digits or hyphens, a dot, and exactly 86 letters, digits, underscores or hyphens. A full stop after it is punctuation. Let the server decide which product it belongs to. Never search other chats for a code.

In either Claude host, start every new install, update, repair and add-app step in the person's current mode. The only reason to ask them to switch to Manual is the auto mode stop for the setup command described below. Keep all other steps in the mode the person is already using.

Run exactly one setup command, with no tool stdin, here-document or code-bearing environment variable:

```sh
<script> --code-from-chat --app <current app> --session-id "<current session id>"
```

Use this chat's host-provided session id only. In Claude Code use `CLAUDE_CODE_SESSION_ID` or `CLAUDE_SESSION_ID`, or the current session id the host gives you. In Codex use `CODEX_THREAD_ID`. Never use the newest file or guess an id. The script uses TimeSaver's already-installed Bun to read the Claude Code file named for that session under its projects folder, or the Codex file whose first metadata row matches the thread id under its sessions folder. It reads only user messages in that chat. Its answer goes into the setup process, never a tool output or temporary file. If there is no code, it prints the no-code sentence above for a new install, or the code-on-its-own sentence for a chosen step; relay it and stop. The newest message that holds anything shaped like a code decides, wherever the code sits in it and even when it is wrong: if that message does not hold exactly one valid code and nothing else shaped like one (a code one character short or long, say, or two codes), the script prints `Sorry, setup couldn’t use that code. Please copy the full MINDy access code from the message it came in, then type /install-bwm with it.`, or for a chosen step `Sorry, setup couldn’t use that code. Please copy the full MINDy access code from the message it came in and send it on its own.`, and never uses an earlier code instead; relay it and stop. After the chosen-step sentence, a next message that is the code on its own carries on with the step already chosen, as above. If this chat cannot be identified or read, it prints `Sorry, we couldn’t read your code from this chat. Please start a new chat and type /install-bwm with your code there.` Relay it and stop; typing again in an unreadable chat cannot help. If TimeSaver's reader cannot run, it prints `Sorry, we couldn’t read your code because MINDy TimeSaver needs repairing. Please type /install-mts to repair TimeSaver, then try /install-bwm again.` Relay it and stop. Never fall back to showing a code in a command or permission box.

Use these tool labels exactly:

- Permission title: `Install Build With MINDy`
- Permission description or justification: `Install Build With MINDy in your home folder and add it to your apps.`
- Running line or Bash description: `Install Build With MINDy`
- Successful running line: `Installed Build With MINDy`

The running line and the successful running line belong to the setup command alone. No check before it carries them, not even the read-only check above.

For a chosen update in either Claude host, use `Check for a Build With MINDy update` for the permission title and running line or Bash description, and `Check for and apply a Build With MINDy update.` for the permission description or justification. Use Setup's actual result for the confirmation.

For a chosen repair in either Claude host, use `Repair MINDy` for the permission title and running line or Bash description, and `Check for an update and repair the MINDy files in your home folder.` for the permission description or justification. Use Setup's actual result for the confirmation.

In Claude Code, resolve the host-supplied plugin folder to a quoted literal absolute path for `<script>`, ending in `/scripts/mindy-setup.sh`. Never leave a variable in braces in the command. If host context gives the current session id, pass its literal value as shown. Otherwise omit `--session-id` and its value so the setup script reads the current session id from its own environment. Do not run a separate `printenv` or `ps` command. Use the actual host context to identify Local Code in the Claude app and append `--claude-local` there. This registers the private full plugin at user scope, using the CLI when present and the same local records when it is absent.

In the ChatGPT app (Codex), this skill's `SKILL.md` was given to you by its absolute path, and the plugin folder is two levels above the `install-bwm` skill folder, so `<script>` is the quoted absolute path `<plugin folder>/scripts/mindy-setup.sh`. On Windows, use the setup command written out for it above instead.

The script must run with network access and outside the sandbox: it gets the signed install package from MINDy's server and saves it in the person's home folder, outside the current folder. Inside the sandbox it cannot reach the server, and it would then wrongly tell the person to check they are online. Never run it inside the sandbox first to see whether it works. Run it outside the sandbox from the first try, by your app's own way of doing that: in Claude Code, whose sandbox is off unless the person turned it on, run the command with the sandbox disabled (`dangerouslyDisableSandbox: true`) only when your Bash tool's instructions describe a sandbox, and otherwise run it as an ordinary command without `dangerouslyDisableSandbox`; in the ChatGPT app (Codex), make the one request in the ChatGPT app paragraph below. If your app will ask the person before it runs the command, first say exactly the allow-it-this-once sentence for the step the person chose, from the list below. In Local Code in the Claude app when the current mode is Manual, always say that allow-it-this-once sentence immediately before the setup command or its permission request. Otherwise, if your app can run the command outside the sandbox without asking (Codex set to never ask or to full access), just run it, without that sentence. Only if the person declines, do not run it, and say exactly that step's words for a decline, from the same list. In Claude Code, if the tool result says the setup command was denied by the auto mode classifier, do not run it again and do not suggest adding permission rules or changing settings; say exactly the message for where the person is. In Local Code in the Claude app, where the setup command carries `--claude-local`: `Auto mode stopped setup, because it's careful about anything that installs from the internet. Fair enough. Click + beside the message box, then Permission mode, then Manual. (In older versions, the mode is at the bottom of the window.) Then click in the message box, press the up arrow, press Return (Enter on a PC), and choose Allow once when it asks, and setup will carry on.` In Claude in a terminal: `Auto mode stopped setup, because it's careful about anything that installs from the internet. Fair enough. Press Shift and Tab together until the line under the box says manual mode on. Then press the up arrow, press Return, and choose Yes (not the don't ask again option) when it asks, and setup will carry on.`

The sentences go by the step the person chose, in every app:

- A new install, or adding MINDy to another app: `Setup needs to reach the internet and save Build With MINDy in your home folder. When your app asks, allow it this once.` If the person declines: `Setup needs that permission to install Build With MINDy. Ask me again when you're ready.`
- A chosen update: `Setup needs to reach the internet to check for an update and save it in your home folder. When your app asks, allow it this once.` If the person declines: `Setup needs that permission to check for an update. Ask me again when you're ready.`
- A chosen repair: `Setup needs to reach the internet and repair the MINDy files in your home folder. When your app asks, allow it this once.` If the person declines: `Setup needs that permission to repair MINDy. Ask me again when you're ready.`

In the ChatGPT app and Codex on Windows, skip the next paragraph, its command and its request for folders: running the setup command written out for them above is itself the request.

In the ChatGPT app (Codex), the app lets the command reach the internet and edit only the folders you ask for, and setup edits three folders in the person's home folder: `mindy`, where MINDy goes; `.mindy`, where setup keeps its install package and its notes; and `.codex`, where setup adds MINDy to this app. Asking for fewer stops setup part way, and asking again for each missing folder means another stop each time. So make one request, before setup runs, for the internet and all of these folders together. First, with one ordinary command inside the sandbox, which asks the person nothing, find the full path of the person's home folder and whether Claude Code is on this computer too: `printf '%s\n' "$HOME"; if command -v claude >/dev/null 2>&1 || test -x "$HOME/.local/bin/claude" || test -x "$HOME/.claude/local/claude"; then printf '%s\n' BWM_CLAUDE_PRESENT; fi`. Its first line is `<home>`. A second line means Claude Code is on this computer and setup adds MINDy to it as well, so `<home>/.claude` is a fourth folder in the same request. Then call the `request_permissions` tool once, with `{"network": {"enabled": true}, "file_system": {"write": ["<home>/mindy", "<home>/.mindy", "<home>/.codex"]}}`, adding `"<home>/.claude"` to that list when Claude Code is on this computer. Say the step's sentence above about allowing it this once just before this call. The app then asks the person once to let it connect to the internet and edit those folders. Never ask for the folders one at a time. An answer whose `permissions` is empty is a refusal, even when it doesn't say so: do not run setup. If the app's reviewer rejects the request, go by **When the app's reviewer rejects setup** below. When the person allows it, run the setup command straight away, in the same turn, as an ordinary command with no `sandbox_permissions`. Only if the `request_permissions` tool is not offered to you, instead run the setup command once with escalated permissions (`sandbox_permissions: "require_escalated"`) and a one-line justification for the step the person chose, which never contains the code. It is `Install Build With MINDy in your home folder and add it to your apps.` for a new install or for adding MINDy to another app, `Check for a Build With MINDy update and save it in your home folder.` for a chosen update, and `Check for an update and repair the MINDy files in your home folder.` for a chosen repair. When Codex is set to never ask or to full access, request nothing, give no `sandbox_permissions` and just run it, as the paragraph above says. Wait for setup until it exits, as said above for Windows.

In either Claude host, if the auto mode classifier stopped the setup command and the person then ran it in Manual, relay the setup result and immediately say exactly the sentence for where the person is. In Local Code in the Claude app, where the setup command carries `--claude-local`: `You can switch back to Auto now: click the X beside Manual, under the message box. (If there's no X, choose Auto where you chose Manual.)` In Claude in a terminal: `You can switch back to Auto now: press Shift and Tab together until the line under the box says auto mode on.` Apply this to every setup result, including a stop reported by the script, before any follow-up or ending the reply. Omit this sentence in every other case, including when Setup ran without an auto mode stop.

**When the app's reviewer rejects setup.** This is only for the ChatGPT app and Codex, on a Mac or a PC, and only in two cases: the app answers the setup command itself with `This action was rejected due to unacceptable risk`, so setup never started; or, on a Mac, the app says that its own reviewer rejected the `request_permissions` request for setup. When the person refused, or you can't tell whether it was the person or the reviewer, the words for a decline above stay. A rejected check before setup is not this case. The first time, say exactly the following and stop. Run nothing else and try no other way: not with escalated permissions instead, and not folder by folder.

Sorry, the app's own safety check stopped setup, so nothing was changed. That's the app's check, not MINDy's. Setup sends your MINDy access code to MINDy's own server, gate.mindy.build, to check it, and then saves MINDy's files on this computer. If you're happy with that, send: **Yes, send my access code to gate.mindy.build and carry on.**

Only after the person's clear yes to that in this chat, do the same once more, unchanged, for the step they chose: the same setup command with the same `sandbox_permissions` or, when it was the request on a Mac, the same request with the same folders and nothing added, and then setup as always. Anything else they say is not a yes. If the app's reviewer rejects it again, say exactly the following and stop. Do not run it a third time.

Sorry, the app's own safety check stopped setup again, so nothing was changed. Please message the BWM group for help.

**When setup couldn't start on a PC.** This is only for the ChatGPT app and Codex on Windows, for every step: a new install, an update, a repair or adding an app. An answer to the setup command that holds nothing but Git Bash's own error, on one line or several, with words like `fatal error - NtCreateDirectoryObject`, means that the command ran inside the sandbox: setup never started and nothing was changed. If even one line of setup's own is there, setup did start, and this is not that case. Don't show the person the error. Run the same setup command once more with `sandbox_permissions: "require_escalated"` and the step's one-line justification from above, and change nothing else. If the app's reviewer rejects that run, go by **When the app's reviewer rejects setup** above. If it gives nothing but such an error again, say exactly the following and stop. Do not run it a third time.

Sorry, setup couldn't start the Windows tools it needs. Reopen your app and try $install-bwm again. If setup still stops, ask in the BWM group.

If Setup prints `Sorry, setup couldn’t make a temporary file on your Mac, so this run stopped before installing Build With MINDy. Please start a new chat and type /install-bwm with your Build With MINDy access code. If setup still stops, please message the BWM group for help.` relay it exactly and stop.
If Setup prints `Sorry, setup couldn’t finish because it couldn’t make a temporary file on your Mac. Build With MINDy’s files are in your mindy folder. Please start a new chat and type /install-bwm with your Build With MINDy access code. If you’re offered a choice, choose Repair MINDy. If setup still stops, please message the BWM group for help.` relay it exactly and stop.

When the script stops before it finishes, relay every line it printed, exactly as printed and in order, then stop. Add nothing of your own: no guessed cause, repair suggestion or other route unless Setup's own printed lines give one. The already-installed offer below applies only to a successful already-installed outcome, never to a failed run.

For a chosen update in either Claude host, unless Setup printed `Build With MINDy is now in a folder called mindy in your home folder.` (which finishes a cut-off install and follows the successful-install paragraphs below), relay the update result and any other member lines Setup prints, in order. Then give the safety-check sentence for Claude below only when its rule says, and stop. Do not give the install next-step lines or offer another update. The update result includes any instructions the person needs for their next session. Handle the pet marker and the hooks marker as below. On Windows, apply this same rule to the lines from the Windows script.

For a chosen repair in either Claude host, unless Setup printed `Build With MINDy is now in a folder called mindy in your home folder.` (which finishes a cut-off install and follows the successful-install paragraphs below), relay Setup's repair result and any other member lines Setup prints, in order. Then give the safety-check sentence for Claude below only when its rule says, and stop. Handle the pet marker and the hooks marker as below.

When it says `MINDy is already installed.`, relay it, then offer `Would you like us to check for an update, repair MINDy, or add it to another app?` In either Claude host, wait for the person's answer as in the early check. In the Codex hosts, then give this host's lines below. Run no further script unless the person chooses a step.

When Setup has printed the successful install sentence below, show `![MINDy](<${CLAUDE_PLUGIN_ROOT}/assets/mindy-message-icon.png>)` before you write any of its lines, in every app. Resolve `${CLAUDE_PLUGIN_ROOT}` to this plugin's absolute folder supplied by the host, or move up two directories from the folder containing this skill file. Use the host's image-viewing tool to display those image bytes inline at this moment. Write no words of your own before or after the picture, such as that setup succeeded or that you are showing it. In a connected-folder chat, use its image tool, never a cloud shell file path. Do not print that local Markdown image expression, a text link, the word MINDy as a substitute, or the file path. If the host cannot display image bytes, continue without a picture. A text-only Terminal cannot display this PNG as an inline image; skip the image read and never print its path. Then give every line below in one last message, and run nothing after it: an app can fold away or shorten what you said before your last command.

In either Claude host or an unknown host, when it says `Build With MINDy is now in a folder called mindy in your home folder.` (including after a chosen update or repair that finished a cut-off install), relay all of Setup's member lines exactly in their printed order (including the apps set up, any app left out and the close-chats line after an update), except the pet marker and the hooks marker handled below. Then give this host's lines below exactly, one per line, in order. In either Claude host, the safety-check sentence for Claude below then comes last, only when its rule says. For an unknown host, give the complete conditional ChatGPT block below, but only when Setup has not already printed `If you are in the ChatGPT app:`, as it does with `--app codex`.

In the Codex hosts, after an install, update, repair or add-app step, relay every member line Setup prints, exactly and in order, except the pet marker handled below. When Setup ends with the lines from `If you are in the ChatGPT app:` to `In other apps, start a new chat and type $mindysetup`, and sometimes one more that begins `The next time you type codex`, `If Codex says "Hooks need review"` or `MINDy's safety check isn't on`, relay all of them in the same reply, even in the ChatGPT app: you cannot see the person's window. They are this host's lines below, so do not add those again.

Setup prints `I repaired the MINDy files and install record on this computer. MINDy is up to date.` after a repair, and `The latest version of MINDy is installed.` when an update or an added app finds nothing to do. In either Claude host, neither sentence adds lines of its own.

**The hooks marker.** Setup, and its preflight on a PC, can print one of the three lines below. It is for you alone: never relay it, wherever it stands. It decides the safety-check sentence in every block below and the safety-check sentence for Claude. Without any of them, that sentence is as written there.

- After `MINDy's hooks are in place for Codex.`, give the following in its place, and in Claude end it with `Then start a new chat in the ChatGPT app.` as there:

MINDy's safety check works in the ChatGPT app only after you switch it on. You do this once, and it stays on when MINDy updates. Click your account name at the bottom left of the app, then Settings. Type hook in the search box and click Hooks. If User config says "need review", click it. MINDy's own hooks are listed there. If you've added hooks of your own, they're in the same list, so check you're happy with those too. Then click Trust all. The app warns that hooks may be unsafe.

- After `MINDy's hooks for Codex need nothing from you.`, leave the safety-check sentence out and give the other lines as they are. In Claude, then say nothing about the ChatGPT app.

- After `MINDy has looked for its hooks in Codex.`, give the following in its place, in Claude too, and add nothing to it:

MINDy's safety check isn't on in the ChatGPT app or Codex, so MINDy won't check commands there. They don't list MINDy's hooks. If this computer belongs to a company, its rules may allow only the company's own hooks, and the person who looks after it can tell you. For other help, open https://install.mindy.build/help

In Claude Code (the Claude app and the Terminal):

Next, start a new session and type /mindysetup

In the ChatGPT app:

MINDy's safety check works in the ChatGPT app only after you switch it on, and each update switches it off again. To switch it on, click your account name at the bottom left of the app, then Settings. Type hook in the search box and click Hooks. If Build With MINDy says "need review", click it, then Trust all. The app warns that hooks may be unsafe. The ones listed there are MINDy's own.
Click Plugins in the sidebar, then click the round-arrows button beside Search plugins. Next, look at the top left of the app: if it says ChatGPT, click it and choose Codex. Then click New chat and type $mindysetup

In a Codex-marked host, including Codex outside the ChatGPT app:

If you are in the ChatGPT app:
MINDy's safety check works in the ChatGPT app only after you switch it on, and each update switches it off again. To switch it on, click your account name at the bottom left of the app, then Settings. Type hook in the search box and click Hooks. If Build With MINDy says "need review", click it, then Trust all. The app warns that hooks may be unsafe. The ones listed there are MINDy's own.
Click Plugins in the sidebar, then click the round-arrows button beside Search plugins. Next, look at the top left of the app: if it says ChatGPT, click it and choose Codex. Then click New chat and type $mindysetup
In other apps, start a new chat and type $mindysetup

In an unknown host:

If you are in the ChatGPT app:
MINDy's safety check works in the ChatGPT app only after you switch it on, and each update switches it off again. To switch it on, click your account name at the bottom left of the app, then Settings. Type hook in the search box and click Hooks. If Build With MINDy says "need review", click it, then Trust all. The app warns that hooks may be unsafe. The ones listed there are MINDy's own.
Click Plugins in the sidebar, then click the round-arrows button beside Search plugins. Next, look at the top left of the app: if it says ChatGPT, click it and choose Codex. Then click New chat and type $mindysetup
In other apps, start a new chat and type /mindysetup

In either Claude host, after a finished install, update, repair or add-app step, give the safety-check sentence for Claude below only when Setup's own lines show that it has just set up or updated MINDy in the ChatGPT app or Codex as well. On a Mac those lines are `I set up MINDy for Claude Code and ChatGPT. Follow the next steps below to start using it.`, `I set up MINDy for ChatGPT. Follow the next steps below to start using it.` and `Close any ChatGPT chats you opened before this update, then start a new one.` On a PC they are `I set up MINDy for Claude Code and Codex.` and `Close any Codex chats you opened before this update, then start a new one.` No other line counts, even one that names ChatGPT or Codex, such as the line about an app left out or the one about closing Claude Code or ChatGPT chats. When Setup printed none of them, add nothing about the ChatGPT app. Give it once, as one line, after every line Setup printed and after anything else you give from Setup's result, such as the switch back to Auto or this host's next-step line. Never give it after a stop.

The safety-check sentence for Claude:

MINDy's safety check works in the ChatGPT app only after you switch it on, and each update switches it off again. To switch it on, click your account name at the bottom left of the app, then Settings. Type hook in the search box and click Hooks. If Build With MINDy says "need review", click it, then Trust all. The app warns that hooks may be unsafe. The ones listed there are MINDy's own. Then start a new chat in the ChatGPT app.

When the script also printed the line `MINDy's Codex pet is in place.` and you are in the ChatGPT app (Codex), then after the steps above say `MINDy's in your pets list now too, if you'd like to choose it.` Without that line from the script, say nothing about a pet. Never relay the script's pet line itself.

Never print the code back. Read only the local registration and install receipts for the early checks. Only the script reads this chat for the code. Do not read or change unrelated folders.
