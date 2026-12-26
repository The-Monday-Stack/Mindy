---
name: mindyhelp
description: Use /mindyhelp for the short how-to, what MINDy TimeSaver can do or moving your saves folder.
user-invocable: true
---

In the ChatGPT app and Codex, TimeSaver's commands start with `$` in place of `/`. There, every TimeSaver command you show the person starts with `$`, such as `$mindyend` or `$install-mts`, including inside sentences you are told to say exactly and messages you relay. In Claude, keep `/`. A sentence that tells the person what to type in a named app keeps that app's form, such as `type /install-mts in Claude`.

Use commas, colons or full stops in every reply to the person. Never use an em dash.

If this chat already shows the read-only-disk TimeSaver message, or a read-only inspection of the installed `<home>/.timesaver/writer/pending/` records finds a waiting record whose `cause` is `readOnly`, lead straight into the move route below. This exception takes precedence over the bare /mindyhelp how-to. Do not change a setting or move anything until the person supplies a destination. Say exactly: `Your saves folder is on a disk that can't be written to. Where would you like me to move your saves?` <!-- Mike approved, 15 November 2026 (Event 4295154). --> In a remote chat, use the local-session instruction below first. The move copies a read-only source without changing it. In a restricted session, follow the move route's sandbox and permission rules below. Never tell the person to make the old disk writable before moving.

<!-- windows-powershell:start -->
### PowerShell on Windows (Windows PowerShell or pwsh)

Skip this block unless your commands run through PowerShell on the local Windows computer in Codex or the ChatGPT app, using either Windows PowerShell or pwsh.

For ordinary help, use the existing help replies below without running an engine command. If the existing read-only check applies, inspect the pending records through the host's file tools.

For a move, get the destination first. Use the existing permission, refusal and one-retry rules below, with this PowerShell form in place of the shell command for every attempt. Use an absolute Windows destination as one JSON argument. Set the tool's working directory outside both the current saves tree and the destination tree, including on a retry. The home folder is suitable when it is outside both trees. Use a different work directory if either tree contains it. Keep the PowerShell process in that directory while the move runs.

Use the resolved host path of this active `SKILL.md` from the skill context, expanding the locator if needed. Go up two directories from the folder containing that file to find the plugin. Use that path even if another version is on disk. Put it in a single-quoted PowerShell string, doubling any straight or curly single quote in the path.

Run this form with `login: false` where the tool offers it. Replace the placeholder line with one JSON request on one line. Use JSON string escaping for quotes and backslashes. Keep the JSON in the literal here-string with each delimiter on its own line. If the tool returns a running process, wait for that process to finish before using its output.

```text
$plugin = '<absolute plugin folder>'
$request = @'
<one JSON request below>
'@
exit ([int](& ([ScriptBlock]::Create([IO.File]::ReadAllText([IO.Path]::Combine($plugin, 'hooks\codex-windows.ps1')))) 'Command' $request $plugin))
```

```json
{"args":["timesaver-install/runtime/move.ts","<absolute destination>"]}
```

The move waits for active workers. Its success line supplies the new folder's place in ordinary words. Use that place in the existing reply `Your saves are now <folder-place>.` Keep paths internal and relay the other lines as the move rules below direct. Relay a launcher home, setup or update message if it stops there.

<!-- windows-powershell:end -->

When the person asks in plain words to move their saves folder, ask for the destination if they have not given it. In the Claude app outside Local Code, say exactly: `Moving your saves folder has to happen on your own computer, and this chat runs somewhere else. Click the </> button, choose Local (older versions say This computer), and ask me there.` Keep their destination for that step and stop. In a local session, run `"$HOME/.timesaver/plugin-marketplace/plugins/timesaver/scripts/bun-runtime.sh" timesaver-install/runtime/move.ts "<destination>"`. Run this one move command outside the app's sandbox, because inside one the move can't check whether another session is still saving, and it writes to the current saves folder and its parent, the destination's parent and the home folder's `.timesaver` folder. In Claude Code, run it with `dangerouslyDisableSandbox: true`, so the person answers Claude Code's usual permission question for it. Every other command stays in the sandbox. In the ChatGPT app or Codex, run it with `sandbox_permissions: "require_escalated"` and the reason `Move your MINDy TimeSaver saves folder on this computer.` `request_permissions` is never enough for the move, because it keeps the sandbox. If the person declines that permission, say exactly `Sorry, MINDy TimeSaver hasn't moved your saves because it needs your permission to check whether another chat is still saving. Your saves are where they were. If you'd like help moving them, please type /mindyteam.` and stop. If the app has no sandbox to leave, as on Windows, run the command as it is. If a run inside a sandbox prints `Sorry, MINDy TimeSaver couldn’t move your saves. It couldn’t check whether another chat was still saving. Please type /mindyteam for help moving your saves.` or `Sorry, MINDy TimeSaver couldn’t finish moving your saves. It couldn’t check whether another chat was still saving, and some saves may already be in the new folder. Team MINDy will help you finish the move. Please leave both folders where they are and type /mindyteam. Sorry this has left you with more to do.`, do not relay it: run the same command once more outside the sandbox as above. In the ChatGPT app and Codex the printed line has `$mindyteam` in place of `/mindyteam`, and it is still the same line. Relay either line from a run outside the sandbox, or at once when the app has no sandbox to leave. After that, never run the command again and never move the folder by hand. The destination can be outside the home folder, on another disk or inside a cloud-synced folder. Its parent must be reachable. If the destination holds other files, the saves go in a timesaver folder inside it. A timesaver folder already there stops the move. The command waits for active workers. Its success line names the new location as a full path: keep that path internal. Say `Your saves are now <folder-place>.` and relay any other line it prints exactly. Only in Local Code in the Claude app, append `For any NEW chat, click the speech bubble at the top of the left sidebar, then + New. Then click + beside the message box, choose Add folder, and pick your saves folder <folder-place>.` On a PC, where your environment gives the platform as Windows (`win32`), append `For any NEW chat, click **</>**, then **+ New**, and choose **Local** (older versions say **This computer**).` there in its place. Replace `<folder-place>` with the new location in plain words, the way setup says it: `in a folder called timesaver in your home folder`, `on your Desktop, in a folder called timesaver`, `in your Documents, in a folder called timesaver`, `in your Google Drive, inside Work, in a folder called timesaver`, or `on <disk name>, in a folder called timesaver`. Never print a full path. Stop without setup or saving. Never move the folder by hand.

If the person asks what MINDy TimeSaver can do, or chooses "show me what it can do", say exactly:

> MINDy TimeSaver saves what you asked, decided and did, so your AI can pick up earlier work.
>
> Type /mindyend at the end of a session to save it.
> Use /mindysave to keep the words of a chat.
> Use /mindyload to give your AI all the context it needs for any work you've saved.
> Use /mindysearch to search for anything in your TimeSaver.
> Use /mindyteam to send a bug report, give feedback or ask a question.
> Use /mindyhelp for a reminder of these instructions.
>
> Use /timesaver-off to stop saving, /timesaver-on to switch it back on, or /timesaver-remove to remove MINDy TimeSaver.
>
> 1. It's simple - just one command at the end of the chat and everything you and your AI needs to remember is right there whenever you need it.
> 2. The more sessions you TimeSave, the more time you save to get a fresh AI chat up to speed. One quick /mindyload and MINDy finds all the crucial context.
> 3. Your TimeSaver is a carefully curated set of files on your computer which you can copy, sync and save anywhere. Your context remains yours alone.
> 4. MINDy TimeSaver works with Claude and ChatGPT Work/Codex (more coming soon). So you can use the same TimeSaves with either of them and you're not held captive by any corporation's context capture policy.
>
> All your TimeSaves stay in your own folder on this computer.

 Stop without running a command or describing another app.

For /mindyhelp, show only these lines, exactly. Do not run a command or change anything.

Type /mindyend at the end of a session to save it.
Use /mindysave to keep the words of a chat.
Use /mindyload to give your AI all the context it needs for any work you've saved.
Use /mindysearch to search for anything in your TimeSaver.
Use /mindyteam to send a bug report, give feedback or ask a question.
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

<!-- MIKE'S WEBSITE AND OFFERS: BEGIN -->

<!-- MIKE'S WEBSITE AND OFFERS: END -->
