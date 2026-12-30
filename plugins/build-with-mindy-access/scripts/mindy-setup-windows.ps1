# Entry from the public plugin under Git Bash, or for Codex's preflight on Windows, Windows PowerShell itself. Keep secrets in this process or a private pipe.
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
# Only Windows PowerShell's own modules, whatever started it: through Git Bash, the ChatGPT app's PowerShell 7 passes on
# its own module folders, and Windows PowerShell cannot load PowerShell 7's security module (Get-Acl).
$env:PSModulePath = [IO.Path]::Combine($PSHOME, 'Modules')
$gate = 'https://gate.mindy.build/mindy'
$codePattern = '[A-Za-z0-9-]{3,32}\.[A-Za-z0-9_-]{86}'
# A stop names MINDy's commands as the person's app starts them, as commandsForTheApp does in
# MY-MIND/MY-SYSTEM/utilities/commands-for-the-app.ts: $ in the ChatGPT app (--app codex), and as written in
# Claude Code or when no app was named. A sentence that names Claude keeps its /, as it does there: SavedCode
# sends the person to Claude Code, and Apps gives both apps' commands.
function ConvertTo-MindyAppWords([string]$Words) {
    if ($app -ne 'codex') { return $Words }
    return -join ([regex]::Split($Words, '(?<=[.!?][ \t]+)(?![ \t])') | ForEach-Object {
        if ($_.Contains('Claude')) { $_ }
        else { [regex]::Replace($_, '(?<![\w.~/\\:=$-])/(myreportsoff|mybackupmap|myreportson|install-bwm|install-mts|mydiagnose|mylandmark|mindysetup|mybotport|myexplain|myoptions|mysquashy|mindyteam|mybackup|mysearch|chatpath|myjoe90|myskill|bwmteam|myarea|mykeys|myload|mymind|mynext|mysave|my101|myaim|myarc|myend|mymap|my)(?![\w/\\-]|\.\w)', '$$$1') }
    })
}
$messages = @{
    Home = "Sorry, setup couldn't find your home folder. Tell the BWM group what happened."
    Capture = "Sorry, setup couldn't find MINDy TimeSaver on this computer. If you've already installed it, ask the BWM group for help. Otherwise, add MINDy TimeSaver where you add plugins and type /install-mts."
    CaptureRepair = "Sorry, Build With MINDy found TimeSaver but couldn't open it. Type /install-mts to repair TimeSaver, then try /install-bwm again."
    Chip = "Sorry, setup stopped because Build With MINDy doesn't run on this PC's processor yet, so nothing was installed. If you'd like help checking which computer you can use, ask in the BWM group."
    Chat = "Sorry, we couldn't read your code from this chat. Please start a new chat and type /install-bwm with your code there."
    SavedCode = "Sorry, setup couldn't read the MINDy access code saved on this PC. Open Claude Code from PowerShell, type /install-bwm, and choose the same option again."
    ChosenMalformed = "Sorry, setup couldn't use that code. Please copy the full MINDy access code from the message it came in and send it on its own."
    Malformed = "Sorry, setup couldn't use that code. Please copy the full MINDy access code from the message it came in, then type /install-bwm with it."
    Code = 'This needs your MINDy access code, which came in the message with your install steps. Type /install-bwm, a space and your code, all on one line.'
    DifferentCode = "Sorry, a different MINDy access code is already saved for you on this PC. {0} Type /install-bwm with that earlier code, please. If you can't find it, {1}"
    ChosenCode = 'This needs your MINDy access code, which came in the message with your install steps. Type your code on its own and send it.'
    Scratch = "Sorry, setup stopped before installing Build With MINDy because it couldn't make a temporary file on this computer. {0} Start a new chat and type /install-bwm with your Build With MINDy access code. If setup still stops, {1}"
    Apps = "Sorry, MINDy couldn't find an app it can set up on this PC. {0} Open Claude and type /install-bwm, or open the ChatGPT app and type `$install-bwm, with your access code. If you can't get to that command, {1}"
    Trust = "Sorry, setup couldn't verify the Build With MINDy download. {0} Try /install-bwm again with your access code. If it stops again, {1}"
    Setup = 'Sorry, setup stopped while installing MINDy on this computer. Tell the BWM group which step stopped and what you saw.'
    PrivateFolders = 'Sorry, setup stopped while checking the private folders it needs on this PC. {0}'
    # The setup server's refusals, in the words of mindy-setup.sh. member-sentences.test.ts holds the two together.
    NotIssued = "Sorry, setup couldn't use that code. It looks like a MINDy TimeSaver code, and the two products use different codes. Nothing was installed. Type /install-bwm with your Build With MINDy access code, please."
    NotIssuedSaved = "Sorry, the saved access code couldn't install Build With MINDy. Nothing was installed. If you have a newer Build With MINDy code, please type /install-bwm with it. Otherwise, message the BWM group for help."
    NotActive = "Sorry, this access code is no longer active, so setup couldn't install Build With MINDy. {0} If you have a newer code, please type /install-bwm with it. Otherwise, message the BWM group and let us know."
    NotActiveSaved = "Sorry, the saved access code is no longer active, so setup couldn't install Build With MINDy. {0} If you have a newer code, please type /install-bwm with it. Otherwise, message the BWM group for help."
    NotActiveUnsent = "Sorry, this access code is no longer active, so setup couldn't install Build With MINDy. We couldn't receive the details. Please message the BWM group and tell us what happened."
    TooMany = "Sorry, MINDy's setup server is pausing requests from this connection after too many attempts in one minute. Please wait a minute, then type /install-bwm with your access code again."
    TooManySaved = "Sorry, MINDy's setup server is pausing requests from this connection after too many attempts in one minute. Please wait a minute, then type /install-bwm and choose the same step again."
}
# Three lines for the /install-bwm skill alone, as in mindy-setup.sh: which safety-check sentence it says. It never relays them.
$codexHooksToSwitchOn = "MINDy's hooks are in place for Codex."
$codexHooksNeedNothing = "MINDy's hooks for Codex need nothing from you."
$codexHooksNotListed = "MINDy has looked for its hooks in Codex."
# The server's own words for those refusals (build-machine-stack src/mindy-gate-rules.js), compared exactly and never
# shown: every spelling that mindy-setup.sh accepts.
$gateRefusals = @{
    NotIssued = @(
        "This code is not one Mike issued. Check the code in Mike's message, or ask Mike."
        "This is not a MINDY access code, so setup can't use it. Copy the code again in full from the message it came in, then type /install-bwm with it."
        "This is not a MINDy access code, so setup can't use it. Copy the code again in full from the message it came in, then type /install-bwm with it."
        "This is not a MINDY access code, so setup can't use it. Copy the code again in full from the message it came in, then type /mindy with it."
    )
    NotActive = @(
        'This code is no longer active. Ask Mike.'
        "This MINDY access code is no longer active, so it can't download MINDY."
        "This MINDy access code is no longer active, so it can't download MINDy."
    )
    TooMany = @(
        'Too many requests. Wait a minute and try again.'
        "Too many tries from this internet connection in the last minute, so MINDY's download server is pausing for a moment. Wait a minute, then type /install-bwm with your access code again."
        "Too many tries from this internet connection in the last minute, so MINDy's download server is pausing for a moment. Wait a minute, then type /install-bwm with your access code again."
        "Too many tries from this internet connection in the last minute, so MINDY's download server is pausing for a moment. Wait a minute, then type /mindy with your access code again."
    )
}

# The engine's answers that the same step would only get again: the code is refused, this PC has another one, or the person
# changed one of MINDy's files. An update that gets one of them doesn't say to try again.
$repeatedRefusals = $gateRefusals.NotIssued + $gateRefusals.NotActive + @(
    'The Windows enrollment access code did not verify against the built-in member key'
    'The Windows verifier record belongs to another membership or installation'
    'A different Build With MINDy access code is already saved'
    'Refusing to overwrite client-modified owned file: '
)

function Get-JsonFile([string]$Path, [long]$Limit = 4MB) {
    Assert-SetupPath $Path
    $file = Get-Item -LiteralPath $Path
    if ($file.PSIsContainer -or $file.Length -gt $Limit) { throw 'Invalid setup record' }
    ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($file.FullName))
}

function Get-SetupProfile {
    $setupHome = [Environment]::GetFolderPath('UserProfile')
    $sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    $registered = (Get-ItemProperty -LiteralPath "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList\$sid").ProfileImagePath
    if ($setupHome -notmatch '^[A-Za-z]:\\.+$' -or -not [IO.Directory]::Exists($setupHome) -or
        $setupHome -ne [Environment]::ExpandEnvironmentVariables($registered)) { throw 'Windows could not prove the signed-in profile' }
    Assert-SetupPath $setupHome
    $setupHome
}

function Get-NativeChip {
    # WMI reports the physical/virtual processor, even from emulated x64 PowerShell.
    try { $processors = @(Get-CimInstance -ClassName Win32_Processor -OperationTimeoutSec 10) }
    catch {
        # Codex's sandbox refuses that question. The registry holds the PC's own type, the same from emulated PowerShell.
        $value = (Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment' -Name PROCESSOR_ARCHITECTURE).PROCESSOR_ARCHITECTURE
        switch ([string]$value) {
            'AMD64' { return 'x64' }
            'ARM64' { return 'arm64' }
            default { throw "Unsupported Windows processor architecture $value" }
        }
    }
    $architectures = @($processors | Select-Object -ExpandProperty Architecture -Unique)
    if ($architectures.Count -ne 1) { throw 'Windows returned no unique native processor architecture' }
    switch ($architectures[0]) {
        9 { 'x64' }
        12 { 'arm64' }
        default { throw "Unsupported Windows processor architecture $($architectures[0])" }
    }
}

function Get-CaptureRegistration {
    $folder = Join-Path $setupHome 'Library\Application Support\MINDY\memories'
    if (Test-Path -LiteralPath (Join-Path $folder 'timesaver.json')) {
        $script:stopMessage = $messages.CaptureRepair
    }
    Assert-SetupPath $folder
    if (-not [IO.Directory]::Exists($folder)) { throw 'No capture memory is registered' }
    $captures = @(Get-ChildItem -LiteralPath $folder -File -Filter '*.json' | ForEach-Object {
        $record = Get-JsonFile $_.FullName
        if ($record.product -ceq 'timesaver') { $script:stopMessage = $messages.CaptureRepair }
        if ($record.role -ceq 'capture') { $record }
    })
    if ($captures.Count -ne 1) { throw 'There is no unique capture memory registration' }
    $record = $captures[0]
    if ($record.format -cne 'mindy.memory-registration.v1' -or $record.interface -cne 'mindy-memory.v1' -or
        $record.product -cne 'timesaver' -or -not $record.version -or $record.launcher.Count -ne 3) {
        throw 'TimeSaver capture registration is invalid'
    }
    if ($record.operations -isnot [array] -or
        @($record.operations | Where-Object { $_ -cnotin @('folders', 'read-memory', 'write-memory', 'import-old-memory',
            'keep-chat', 'landmark', 'summary-model', 'register-search', 'save-chat') }).Count -or
        @($record.operations | Select-Object -Unique).Count -ne $record.operations.Count) {
        throw 'TimeSaver capture registration has unsupported operations'
    }
    foreach ($entry in $record.launcher[0..1]) {
        if ($entry -notmatch '^[A-Za-z]:[\\/]' -or -not [IO.File]::Exists($entry)) { throw 'TimeSaver registered launcher is unavailable' }
        Assert-SetupPath $entry
    }
    if ([IO.Path]::GetFileName($record.launcher[0]) -ine 'bun.exe') { throw 'TimeSaver did not register its Windows launcher' }
    return $record
}

function Get-ActiveSelection {
    $path = Join-Path $clientRoot '.mindy\release-selection\active-release.json'
    if (-not [IO.File]::Exists($path)) { return }
    Assert-PrivateSetupEntry $clientRoot
    Assert-PrivateSetupEntry $path
    $record = Get-JsonFile $path
    if ($record.format -cnotin @('mindy.active-release.v3', 'mindy.active-release.v4') -or
        $record.version -cnotmatch $versionPattern -or $record.selectionDigest -cnotmatch '^sha256:[a-f0-9]{64}$' -or
        $record.manifestDigest -cnotmatch '^sha256:[a-f0-9]{64}$' -or
        ($record.format -ceq 'mindy.active-release.v4' -and
            (-not $record.harnesses -or @($record.harnesses | Where-Object { $_ -cnotin @('claude-code', 'codex') }).Count))) {
        throw 'The active Windows release record is invalid'
    }
    if ($record.format -ceq 'mindy.active-release.v3') {
        $record | Add-Member -NotePropertyName 'harnesses' -NotePropertyValue @('claude-code', 'codex')
    }
    return $record
}

function Confirm-HomeSelection {
    $path = Join-Path $homeState 'install-state.json'
    if (-not [IO.File]::Exists($path)) { throw 'The Windows home install record is missing after setup' }
    Assert-PrivateSetupEntry $homeState
    Assert-PrivateSetupEntry $path
    $record = Get-JsonFile $path
    if ($record.format -cne 'mindy.delivery-install-state.v1' -or $record.baseRoot -ne $clientRoot -or
        $record.activeReceiptPath -ne (Join-Path $clientRoot '.mindy\release-selection\active-release.json')) {
        throw 'The Windows home install record points to a different active release receipt'
    }
}

function Get-ChatText($Content) {
    if ($Content -is [string]) { return $Content }
    (@($Content | Where-Object { $_.type -cin @('text', 'input_text') -and $_.text -is [string] } | ForEach-Object { $_.text }) -join "`n")
}

function Get-SessionFiles([string]$Folder, [bool]$Recursive) {
    Assert-SetupPath $Folder
    if (-not [IO.Directory]::Exists($Folder)) { return }
    foreach ($item in Get-ChildItem -LiteralPath $Folder -Force) {
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
        if ($item.PSIsContainer) {
            if ($Recursive) { Get-SessionFiles $item.FullName $true }
            else {
                $file = Join-Path $item.FullName "$session.jsonl"
                if ([IO.File]::Exists($file)) { Assert-SetupPath $file; $file }
            }
        } elseif ($Recursive -and $item.Name -like '*.jsonl') { $item.FullName }
    }
}

# The ChatGPT app keeps the open chat's file open for writing, and OpenText refuses a file in that state.
function Open-ChatFile([string]$File) {
    New-Object IO.StreamReader ([IO.File]::Open($File, 'Open', 'Read', 'ReadWrite, Delete'))
}

function Read-ChatCode {
    if ($session -cnotmatch '^[A-Za-z0-9_-]{1,100}$') { throw 'The app supplied no valid current chat identifier' }
    if ($app -eq 'claude-code') {
        $config = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $setupHome '.claude' }
        if ($config -notmatch '^[A-Za-z]:[\\/]') { throw 'The app supplied no native chat folder' }
        $files = @(Get-SessionFiles (Join-Path $config 'projects') $false)
    } else {
        $config = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $setupHome '.codex' }
        if ($config -notmatch '^[A-Za-z]:[\\/]') { throw 'The app supplied no native chat folder' }
        $all = @(Get-SessionFiles (Join-Path $config 'sessions') $true)
        $files = @($all | Where-Object { [IO.Path]::GetFileName($_) -like "rollout-*-$session.jsonl" })
        if (-not $files.Count) {
            $files = @($all | Where-Object {
                try {
                    $reader = Open-ChatFile $_
                    try { $meta = ConvertFrom-Json -InputObject $reader.ReadLine() }
                    finally { $reader.Dispose() }
                    $meta.type -ceq 'session_meta' -and $meta.payload.id -ceq $session
                } catch { $false }
            })
        }
    }
    if ($files.Count -ne 1) { throw 'The current chat could not be identified uniquely' }
    Assert-SetupPath $files[0]
    $attempt = @()
    $identified = $false
    $first = $true
    $reader = Open-ChatFile $files[0]
    try {
        while ($null -ne ($line = $reader.ReadLine())) {
            if (-not $line.Trim()) { continue }
            $row = ConvertFrom-Json -InputObject $line
            if ($app -eq 'claude-code') {
                if ($row.sessionId -cne $session) { continue }
                if ($row.message) { $identified = $true }
                if ($row.type -cne 'user' -or $row.message.role -cne 'user' -or $row.isMeta -eq $true) { continue }
                $content = $row.message.content
            } else {
                if ($first) {
                    $first = $false
                    if ($row.type -cne 'session_meta' -or $row.payload.id -cne $session -or
                        $row.payload.forked_from_id -or $row.payload.forkedFromId) { throw 'The current chat is unmatched or forked' }
                    $identified = $true
                    continue
                }
                if ($row.type -ceq 'session_meta') { throw 'The current chat has conflicting identifiers' }
                if ($row.type -cne 'response_item' -or $row.payload.type -cne 'message' -or $row.payload.role -cne 'user') { continue }
                $content = $row.payload.content
            }
            $words = (Get-ChatText $content).Trim()
            if ($words -match '^(?:<environment_context>|<user_instructions>|# AGENTS\.md instructions)') { continue }
            # The app's own <skill> message, and the link it writes for a skill picked from the $ list,
            # are not the person's words, so no code is looked for in them, as in mindy-setup.sh.
            if ($words -cmatch '^<skill>\s*<name>[^\n]*</name>\s*<path>[^\n]*</path>[\s\S]*</skill>$') { continue }
            $own = [regex]::Replace($words, '\[\$[^\[\]\n]+\]\([^\n]*?[\\/]SKILL\.md\)', ' ')
            $shaped = @([regex]::Matches($own, '(?<![A-Za-z0-9_.-])[A-Za-z0-9_-]{1,64}\.[A-Za-z0-9_-]{16,}') | ForEach-Object { $_.Value })
            # A typed $install-bwm, or one picked from the list, is the same fresh request as /install-bwm, as in mindy-setup.sh.
            if ($shaped.Count) { $attempt = $shaped }
            elseif ($words -match '(?:^[/$](?:[A-Za-z0-9_-]+:)?install-bwm(?:\s|$)|^\[\$?(?:[A-Za-z0-9_-]+:)?install-bwm\]\([^\n]*[\\/]install-bwm[\\/]SKILL\.md\)(?:\s|$)|<command-name>/(?:[A-Za-z0-9_-]+:)?install-bwm</command-name>)') { $attempt = @() }
        }
    } finally { $reader.Dispose() }
    if (-not $identified) { throw 'The current chat has no matching identity' }
    return $attempt
}

function Invoke-SetupProgram([string]$File, [string[]]$Values, [byte[]]$InputBytes, [int]$Seconds = 30, [switch]$EnrollmentEvidence) {
    $info = New-Object Diagnostics.ProcessStartInfo
    $info.FileName = $File
    # The Windows argument format requires doubling trailing slashes and slashes before quotes.
    $info.Arguments = (($Values | ForEach-Object { '"' + ($_ -replace '(\\*)"', '$1$1\"' -replace '(\\+)$', '$1$1') + '"' }) -join ' ')
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.RedirectStandardInput = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $info.WorkingDirectory = $workingDirectory
    foreach ($name in @($info.EnvironmentVariables.Keys)) {
        if ($name -match '^(BUN_|NODE_OPTIONS$|OPENSSL_|MINDY_(ENGINE_ROOT|CONTENT_ROOT|DIR|DELIVERY_|WINDOWS_ENROLLMENT_DIAGNOSTICS$))') { $info.EnvironmentVariables.Remove($name) }
    }
    if ($EnrollmentEvidence) { $info.EnvironmentVariables['MINDY_WINDOWS_ENROLLMENT_DIAGNOSTICS'] = '1' }
    $info.EnvironmentVariables['BUN_RUNTIME_TRANSPILER_CACHE_PATH'] = '0'
    # This setup keeps the path of the person's hooks.json out of its report, so the engine may name it.
    $info.EnvironmentVariables['MINDY_SETUP_KEEPS_HOOKS_FILE'] = '1'
    $info.EnvironmentVariables['HOME'] = $setupHome
    $info.EnvironmentVariables['USERPROFILE'] = $setupHome
    # .NET Framework opens a redirected child's input with [Console]::InputEncoding and writes that
    # encoding's byte-order mark ahead of the bytes below (PC check 7: 106 bytes arrived for 103).
    # Start the child with mark-free UTF-8, then put the previous encoding back. Setting the field
    # leaves the console's code page, which other programs share, as it was. Newer .NET has no such
    # field and already leaves the mark out.
    $inputSetting = [Console].GetField('_inputEncoding', [Reflection.BindingFlags]'NonPublic,Static')
    $previousInput = [Console]::InputEncoding
    try {
        if ($inputSetting) { $inputSetting.SetValue($null, (New-Object Text.UTF8Encoding $false)) }
        $process = [Diagnostics.Process]::Start($info)
    } finally {
        if ($inputSetting) { $inputSetting.SetValue($null, $previousInput) }
    }
    try {
        $output = $process.StandardOutput.ReadToEndAsync()
        $errors = $process.StandardError.ReadToEndAsync()
        if ($InputBytes) { $process.StandardInput.BaseStream.Write($InputBytes, 0, $InputBytes.Length) }
        $process.StandardInput.Close()
        if (-not $process.WaitForExit($Seconds * 1000) -or -not $output.Wait(1000) -or -not $errors.Wait(1000)) {
            & (Join-Path $system 'taskkill.exe') /T /F /PID $process.Id 2>$null | Out-Null
            if (-not $process.HasExited) { $process.Kill() }
            throw "A setup program exceeded its ${Seconds}-second limit"
        }
        @{ Status = $process.ExitCode; Output = $output.Result; Errors = $errors.Result }
    } finally { $process.Dispose() }
}

function Read-SavedCode {
    # Row 8's operation 1 and the same named target. Only the private pipe carries its reply.
    # A failure here is the saved code, not the chat; the steps after this set their own reply.
    $script:stopMessage = $messages.SavedCode
    $helper = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'credential-manager.ps1'))
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($helper))
    $target = '864faf86de699ce56102178c1e41c6ae1013a1af5a74a7bc50c165bc6a91ebca'
    $request = [Text.Encoding]::ASCII.GetBytes(([char]1).ToString() + $target)
    $result = Invoke-SetupProgram $powerShell @('-NoLogo', '-NoProfile', '-NonInteractive', '-EncodedCommand', $encoded) $request
    if ($result.Status -eq 3) { return }
    if ($result.Status -ne 0 -or $result.Output -cnotmatch "^$codePattern\z") { throw 'Windows Credential Manager could not return the enrolled code' }
    return $result.Output
}

function Get-SetupCode {
    $attempt = @()
    for ($retry = 0; $retry -lt 4; $retry++) {
        try { $attempt = @(Read-ChatCode); break }
        catch {
            if ($retry -eq 3) { throw 'The current chat could not be read' }
            Start-Sleep -Milliseconds 150
        }
    }
    if ($attempt.Count) {
        if ($attempt.Count -ne 1 -or $attempt[0] -cnotmatch "^$codePattern\z") {
            $script:stopMessage = if ($action) { $messages.ChosenMalformed } else { $messages.Malformed }
            throw 'The newest chat message has an incomplete or ambiguous access code'
        }
        if ($action) {
            $saved = Read-SavedCode
            if ($saved -and $attempt[0] -cne $saved) {
                $script:stopMessage = $messages.DifferentCode
                # Authenticate the stop with the existing code without putting either in the cause.
                $script:code = $saved
                throw 'The typed access code does not match the enrolled Windows access code'
            }
        }
        return $attempt[0]
    }
    if ($action) {
        # As in mindy-setup.sh, a refusal of the saved code says so and sends the person back to the step they chose.
        foreach ($refusal in 'NotIssued', 'NotActive', 'TooMany') { $messages[$refusal] = $messages[$refusal + 'Saved'] }
        return Read-SavedCode
    }
}

function Invoke-GateRequest([string]$Url, [long]$Limit, [string]$Destination, [string]$Body) {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $request = [Net.HttpWebRequest]::Create($Url)
    $request.AllowAutoRedirect = $false
    $request.Timeout = 10000
    $request.ReadWriteTimeout = 10000
    $request.Headers['Authorization'] = 'Bearer ' + $code
    if ($Body) {
        $request.Method = 'POST'
        $request.ContentType = 'application/json'
        $bytes = [Text.Encoding]::UTF8.GetBytes($Body)
        $request.ContentLength = $bytes.Length
        $out = $request.GetRequestStream()
        try { $out.Write($bytes, 0, $bytes.Length) } finally { $out.Dispose() }
    }
    $timer = [Diagnostics.Stopwatch]::StartNew()
    try { $response = $request.GetResponse() }
    catch [Net.WebException] {
        $failed = $_.Exception.Response
        if ($failed) {
            $status = [int]$failed.StatusCode
            $refused = "Setup server returned HTTP $status"
            $kinds = if ($status -eq 429) { 'TooMany' } elseif ($status -in 401, 403) { 'NotIssued', 'NotActive' }
            try {
                # An answer that is too long, too slow, cut short or not the server's JSON leaves the status alone.
                $source = $failed.GetResponseStream()
                $buffer = New-Object byte[] 4096
                $length = 0
                $timer.Restart()
                while ($kinds -and ($count = $source.Read($buffer, $length, $buffer.Length - $length)) -gt 0) {
                    $length += $count
                    if ($length -eq $buffer.Length -or $timer.Elapsed.TotalSeconds -gt 10) { throw 'The refusal was too long or too slow' }
                }
                $said = (ConvertFrom-Json -InputObject ([Text.Encoding]::UTF8.GetString($buffer, 0, $length))).error
                foreach ($kind in $kinds) {
                    # IndexOf compares each character. PowerShell's own operators pass over the ones that show nothing.
                    if ([Array]::IndexOf($gateRefusals[$kind], $said) -lt 0) { continue }
                    $refused += ": $said"
                    # A refused stop report ($Body) leaves the sentence of the stop it reports.
                    if (-not $Body) { $script:stopMessage = $messages[$kind] }
                }
            } catch { } finally { $failed.Dispose() }
            throw $refused
        }
        throw
    }
    try {
        if ([int]$response.StatusCode -lt 200 -or [int]$response.StatusCode -ge 300 -or $response.ContentLength -gt $Limit) { throw "Setup server returned HTTP $([int]$response.StatusCode) or an oversized response" }
        $source = $response.GetResponseStream()
        $output = if ($Destination) { [IO.File]::Open($Destination, 'CreateNew', 'Write', 'None') } else { New-Object IO.MemoryStream }
        try {
            $buffer = New-Object byte[] 65536
            while (($count = $source.Read($buffer, 0, $buffer.Length)) -gt 0) {
                if ($output.Position + $count -gt $Limit) { throw 'Setup server response was too large' }
                if ($timer.Elapsed.TotalSeconds -gt 120) { throw 'Setup server transfer exceeded its time limit' }
                $output.Write($buffer, 0, $count)
            }
            if (-not $Destination) { return [Text.Encoding]::UTF8.GetString($output.ToArray()) }
        } finally { $output.Dispose(); $source.Dispose() }
    } finally { $response.Dispose() }
}

function Get-GateRelease {
    $metadata = ConvertFrom-Json -InputObject (Invoke-GateRequest $gate 1MB)
    $version = $metadata.'dist-tags'.latest
    if ($metadata.name -cne 'mindy' -or $version -cnotmatch $versionPattern) { throw 'The setup server has no valid latest release' }
    $entry = $metadata.versions.PSObject.Properties[$version].Value
    if ($entry.dist.windowsIntegrity -cnotmatch '^sha512-[A-Za-z0-9+/]{86}==$') { throw 'The setup server has no verified Windows archive for the latest release' }
    return @{ Version = $version; Integrity = $entry.dist.windowsIntegrity }
}

function Test-SetupMarketplaceList([string]$Id, [string]$Json) {
    $parsed = ConvertFrom-Json -InputObject ('{"answer":' + $Json + '}')
    $entries = $parsed.answer
    if ($Id -eq 'codex') { $entries = $parsed.answer.marketplaces }
    if ($entries -isnot [array]) { return $false }
    $count = 0
    foreach ($entry in $entries) {
        if ($entry -isnot [PSCustomObject]) { return $false }
        if ($entry.name -cne 'mindy-marketplace') { continue }
        $count++
        if ($count -gt 1) { return $false }
        if ($Id -eq 'claude-code') {
            $source = $entry.path
            if ($null -eq $source) { $source = $entry.installLocation }
        } elseif ($entry.marketplaceSource -is [PSCustomObject]) {
            $source = $entry.marketplaceSource.source
        } elseif (-not $entry.marketplaceSource) {
            $source = $entry.root
        } else { return $false }
        if ($source -isnot [string] -or $source -notmatch '^[A-Za-z]:[\\/]') { return $false }
    }
    return $true
}

# PC check 9: after the member moved or deleted their mindy folder, Codex still names MINDy's marketplace in
# the folder that is gone and refuses every listing. True only when that is Codex's whole answer, in the words
# the install's Codex clean-up (delivery-harness-transaction.ts) removes, and the folder it names is gone.
function Test-CodexGoneMindyMarketplace([string]$Errors) {
    $lines = @($Errors -split '\r?\n' | ForEach-Object { $_.TrimEnd() } | Where-Object { $_ })
    if ($lines.Count -ne 2 -or $lines[0] -cne 'Error: failed to load marketplace(s):') { return $false }
    $named = [regex]::Match($lines[1], '^- `mindy-marketplace` at (.+): marketplace root does not contain a supported manifest$')
    if (-not $named.Success) { return $false }
    $folder = $named.Groups[1].Value -replace '^\\\\\?\\(?=[A-Za-z]:\\)', ''
    if ($folder -notmatch '^[A-Za-z]:\\') { return $false }
    try { Assert-SetupPath $folder } catch { return $false }
    return -not [IO.Directory]::Exists($folder) -and -not [IO.File]::Exists($folder)
}

# The ChatGPT app keeps its own codex.exe in its versioned Store package, never on PATH. Its commands are told the
# path; Claude's are not, so setup also asks for the package names registered to this person. findWindowsAppCodex in
# MY-MIND/MY-SYSTEM/utilities/inference.ts finds the same file: the name pattern and the key are the same there.
$codexPackagePattern = '^OpenAI\.Codex_(\d+)\.(\d+)\.(\d+)\.(\d+)_[A-Za-z0-9]+__[a-z0-9]+$'
$registeredPackagesKey = 'Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\Repository\Packages'

# .NET reads the names, because Get-AppxPackage needs a module that a PowerShell started from the app may not load.
function Get-RegisteredPackageNames {
    $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($registeredPackagesKey)
    if (-not $key) { return }
    try { $key.GetSubKeyNames() } finally { $key.Dispose() }
}

# Newest version first. Names that cannot be read mean only that no Codex is found here. A person's own account may
# run the file by its full path but may not list WindowsApps, so that folder is never listed.
function Get-AppPackageCodexPaths {
    try {
        $programFiles = @($env:ProgramW6432, $env:ProgramFiles, [Environment]::GetFolderPath('ProgramFiles')) |
            Where-Object { $_ } | Select-Object -First 1
        $names = @(Get-RegisteredPackageNames | Where-Object { [regex]::IsMatch($_, $codexPackagePattern, 'ECMAScript') } |
            Sort-Object -Property { [version](($_ -split '_')[1]) } -Descending)
        foreach ($package in $names) { [IO.Path]::Combine($programFiles, 'WindowsApps', $package, 'app\resources\codex.exe') }
    } catch { }
}

function Get-SetupApps {
    $result = @{}
    foreach ($id in @('claude-code', 'codex')) {
        $name = if ($id -eq 'claude-code') { 'claude.exe' } else { 'codex.exe' }
        $specified = if ($id -eq 'claude-code') { $env:CLAUDE_CODE_EXECPATH } else { $env:CODEX_CLI_PATH, $env:CODEX_APP_RUNTIME_CLI_PATH }
        $candidates = @($specified) + @($env:PATH -split ';' | Where-Object {
            $_ -match '^[A-Za-z]:[\\/]'
        } | ForEach-Object { Join-Path $_ $name }) + @(
            (Join-Path $setupHome ".local\bin\$name"), (Join-Path $setupHome ".claude\local\$name")
        )
        if ($id -eq 'codex') { $candidates += @(Get-AppPackageCodexPaths) }
        $script:appProbeErrors[$id] = 'No native executable candidate was found'
        foreach ($file in $candidates | Where-Object { $_ } | Select-Object -Unique) {
            if ($file -notmatch '^[A-Za-z]:[\\/]' -or [IO.Path]::GetFileName($file) -ine $name -or -not [IO.File]::Exists($file)) { continue }
            try {
                Assert-SetupPath $file
                $probe = Invoke-SetupProgram $file @('--version') $null 10
                if ($probe.Status -ne 0 -or $probe.Output -notmatch '\d+\.\d+') {
                    $script:appProbeErrors[$id] = "The version probe returned exit $($probe.Status) or no version"
                    continue
                }
                $list = Invoke-SetupProgram $file @('plugin', 'marketplace', 'list', '--json') $null 10
                # The install's own Codex clean-up removes that marketplace, so this Codex is set up too.
                if ($id -eq 'codex' -and $list.Status -ne 0 -and (Test-CodexGoneMindyMarketplace $list.Errors)) {
                    $result[$id] = [IO.Path]::GetFullPath($file)
                    break
                }
                if ($list.Status -ne 0) {
                    $script:appProbeErrors[$id] = "The marketplace probe returned exit $($list.Status)"
                    continue
                }
                if (-not (Test-SetupMarketplaceList $id $list.Output)) {
                    $script:appProbeErrors[$id] = 'The marketplace probe returned an invalid list'
                    continue
                }
                $result[$id] = [IO.Path]::GetFullPath($file)
                break
            } catch { $script:appProbeErrors[$id] = $_.Exception.Message }
        }
    }
    return $result
}

function Assert-EnrolledApps($Found) {
    foreach ($id in $active.harnesses) {
        if (-not $Found.ContainsKey($id)) { throw "A previously enrolled app did not pass its setup probes: $($appProbeErrors[$id])" }
    }
}

# Whether Build With MINDy is on in the ChatGPT app and Codex, which share one switch: $true, $false, or nothing when
# Codex does not clearly say. It changes nothing and never stops setup. Naming the marketplace keeps Codex from waiting
# for its remote catalog.
function Get-CodexSwitch([string]$File = $apps['codex']) {
    try {
        $list = Invoke-SetupProgram $File @('plugin', 'list', '--json', '--marketplace', 'mindy-marketplace') $null 10
        if ($list.Status -ne 0) { return }
        $listed = @((ConvertFrom-Json -InputObject $list.Output).installed | Where-Object { $_.pluginId -ceq 'build-with-mindy@mindy-marketplace' })
        if ($listed.Count -eq 1 -and $listed[0].enabled -is [bool]) { return $listed[0].enabled }
    } catch { }
}

# Whether an app itself says that Build With MINDy is on in it. When it does not clearly say, it is not.
function Test-AppHasMindy([string]$Id, [string]$File) {
    if ($Id -eq 'codex') { return (Get-CodexSwitch $File) -eq $true }
    try {
        $list = Invoke-SetupProgram $File @('plugin', 'list', '--json') $null 10
        return $list.Status -eq 0 -and @((ConvertFrom-Json -InputObject $list.Output) | Where-Object {
            $_.id -ceq 'build-with-mindy@mindy-marketplace' -and $_.scope -ceq 'user' -and $_.enabled -eq $true }).Count -gt 0
    } catch { return $false }
}

# Why the engine stopped at our Codex hooks, from its first line: FILE_UNREADABLE or FILE_NOT_WRITTEN with the person's
# hooks.json, or NOT_LISTED, which only a chosen update has words for. $Moment says what they are told: that setup or the
# update stopped, that the repair went through, or that MINDy isn't in the apps yet.
function Read-CodexHooksStop($Result, [string]$Moment) {
    $why = ([string]$Result.Errors -split '\r?\n')[0]
    if ($Result.Status -eq 0 -or $why -cnotmatch '^\{"code":"MINDY_CODEX_HOOKS_([A-Z_]+)",') { return }
    $kind = $Matches[1]
    if ($kind -cin @('FILE_UNREADABLE', 'FILE_NOT_WRITTEN')) {
        try { $script:hooksFile = (ConvertFrom-Json -InputObject $why).hooksFile } catch { }
        if (-not $hooksFile) { return }
    } elseif ($kind -cne 'NOT_LISTED' -or $Moment -cne 'update') { return }
    $script:hooksStop = $kind
    $script:hooksMoment = $Moment
}

# The same words as in mindy-setup.sh, and for mindy recover in codex-hooks-lay.ts. The command is written here in the
# app's own form, because the change to $ passes over a sentence with Claude in it, and a folder can be called that.
function Get-CodexHooksStopWords([string]$Receipt) {
    $setupCommand = if ($app -eq 'codex') { '$install-bwm' } else { '/install-bwm' }
    if ($hooksStop -ceq 'NOT_LISTED') {
        # The receipt has a line of its own, because these words end with an address.
        return @("Sorry, the update stopped before it changed anything, and your MINDy still works as it did. MINDy couldn't put its safety check in its new place for the ChatGPT app and Codex. Type $setupCommand and choose the update again. If it stops here again, open https://install.mindy.build/help", $Receipt).Where({ $_ }) -join [Environment]::NewLine
    }
    $opening = 'Sorry, setup stopped before it changed anything. The ChatGPT app and Codex keep'
    $choice = 'again.'
    $cannot = ", so MINDy can't add its safety check there"
    if ($hooksMoment -ceq 'update') {
        $opening = 'Sorry, the update stopped before it changed anything, and your MINDy still works as it did. The ChatGPT app and Codex keep'
        $choice = 'and choose the update again.'
    } elseif ($hooksMoment -cne 'setup') {
        $opening = if ($hooksMoment -ceq 'apps') { "Sorry, MINDy couldn't be added to your apps yet. The ChatGPT app and Codex keep" }
                   else { "MINDy is repaired, but its safety check can't work in the ChatGPT app or Codex yet. They keep" }
        $choice = 'and choose Repair MINDy again.'
        $cannot = ''
    }
    $lines = if ($hooksStop -ceq 'FILE_UNREADABLE') {
        "$opening their hooks in a file called hooks.json, and something in yours can't be read$cannot. To fix it, start a new chat and paste this:"
        "Please find what can't be read in $hooksFile, tell me what it is, and mend it without removing any of my hooks."
    } else {
        "$opening their hooks in a file called hooks.json, and MINDy couldn't add its safety check to yours. Close any program that has $hooksFile open, then type $setupCommand $choice If it stops here again, start a new chat and paste this:"
        "Please find out why $hooksFile can't be changed, and tell me. Ask me before you put it right, and don't change what's in it."
    }
    return (@($lines) + "Then type $setupCommand $choice $Receipt".Trim()) -join [Environment]::NewLine
}

# Setup before this one was cut off while it added MINDy to the apps. The installed release does that now, in the apps
# that it was chosen for, and only after the checks of the apps that an install makes.
function Complete-AddingToApps($Package, $Found) {
    $script:step = 'checking which apps are on this PC'
    $script:stopMessage = $messages.Apps
    if (-not $found) { $found = Get-SetupApps }
    Assert-EnrolledApps $found
    # Read here as before an update, because finishing one leaves Build With MINDy on in Codex too.
    if ($repairResult.appsNotAdded -ceq 'update' -and 'codex' -cin @($active.harnesses)) { $script:codexWas = Get-CodexSwitch $found['codex'] }
    $script:step = 'activating Build With MINDy'
    $script:stopMessage = $messages.Setup
    $finishArgs = $bunOptions + @((Join-Path $Package.Engine 'delivery-cli.ts'), '--finish-adding-to-apps', '--client-root', $clientRoot)
    foreach ($id in $active.harnesses) { $finishArgs += @("--windows-$id-path", $found[$id]) }
    $finish = Invoke-SetupProgram $Package.Bun $finishArgs $null 320
    Read-CodexHooksStop $finish 'apps'
    $finished = Read-SetupChildResult $finish 'Release activation'
    if ($finished.status -cne 'added-to-apps') { throw 'Release activation did not confirm its result' }
    # Codex was asked again now, just before the plugin came.
    if ($finished.codexHooks) { $script:codexHooks = $finished.codexHooks }
    return $found
}

# The free room for this person on the disk that holds each folder, in bytes. Windows is asked about the folder itself, so
# a disk mounted in a folder and a junction give the disk behind them, and a limit on this person's room counts. A program
# of its own asks, so that an answer that never comes ends at the time limit.
$freeRoomHelper = @'
$ErrorActionPreference = 'Stop'
$folders = (New-Object IO.StreamReader ([Console]::OpenStandardInput()), (New-Object Text.UTF8Encoding $false)).ReadToEnd() -split "`n"
Add-Type -TypeDefinition @"
using System.Runtime.InteropServices;
public static class MindyFreeRoom {
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    public static extern bool GetDiskFreeSpaceEx(string folder, out long free, out long total, out long totalFree);
}
"@
foreach ($folder in $folders) {
    [long]$free = 0; [long]$total = 0; [long]$totalFree = 0
    if (-not [MindyFreeRoom]::GetDiskFreeSpaceEx($folder, [ref]$free, [ref]$total, [ref]$totalFree)) { exit 1 }
    [Console]::Out.WriteLine($free)
}
'@
function Get-FreeRoom([string[]]$Folders) {
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($freeRoomHelper))
    $asked = Invoke-SetupProgram $powerShell @('-NoLogo', '-NoProfile', '-NonInteractive', '-EncodedCommand', $encoded) ([Text.Encoding]::UTF8.GetBytes($Folders -join "`n")) 20
    $rooms = @(([string]$asked.Output).Trim() -split '\r?\n')
    if ($asked.Status -ne 0 -or $rooms.Count -ne $Folders.Count -or @($rooms -cnotmatch '^\d{1,18}\z').Count) { throw 'The free room could not be read' }
    return [long[]]$rooms
}

# An update to another version first looks at the free room, before anything is downloaded. At its most an update took
# 673 MB on a PC and 509 MB on a Mac (measured 27 December 2026), and setup asks for 1 GB on each disk that holds a part:
# the one with the MINDy folder, where setup's own temporary folder is too, and the one with the engine's temporary folder.
# A chosen repair is never asked, also when it brings a newer version: it can be the only way back for somebody whose
# MINDy doesn't start.
$updateRoom = 1000000000
# The disks with too little room, the one with the MINDy folder first. None when there is enough or when it can't be told:
# this look never stops an update by its own fault.
function Get-DisksShortOfRoom {
    try {
        $temporary = @($env:TEMP, $env:TMP, [IO.Path]::GetTempPath()).Where({ $_ }, 'First')[0]
        $folders = $clientRoot, $temporary
        $rooms = Get-FreeRoom $folders
        $seen = @()
        for ($index = 0; $index -lt $folders.Count; $index++) {
            # Behind a junction or a disk mounted in a folder, the letter in the path is not the disk's own.
            $drive = 'this computer'
            try {
                Assert-SetupPath $folders[$index]
                if ($folders[$index] -match '^[A-Za-z]:') { $drive = 'drive ' + $Matches[0].ToUpperInvariant() }
            } catch { }
            if ($rooms[$index] -ge $updateRoom -or ($drive -ne 'this computer' -and $drive -in $seen)) { continue }
            $seen += $drive
            @{ Drive = $drive; Words = "$($rooms[$index]) bytes on $drive, the disk with the $(('MINDy', 'temporary')[$index]) folder" }
        }
    } catch { }
}

function Get-RetainedRelease {
    $retained = Join-Path $clientRoot ('.mindy\system-releases\' + $active.manifestDigest.Substring(7) + '\release-source')
    Assert-PrivateSetupEntry $retained
    return $retained
}

# The installed version clears MINDy's old versions, as the end of an update does. A version from before it could do that
# doesn't name the option in its own file, and is never started for it. What came of it is words for the stop's reason.
function Clear-OldVersions {
    try {
        $retained = Get-RetainedRelease
        $clearCli = Join-Path $retained 'components\mindy-engine\mindy-install\delivery-cli.ts'
        if (-not [IO.File]::ReadAllText($clearCli).Contains('--clear-old-versions')) { return "not cleared, because the installed version can't do that yet" }
        # Confirm-SignedRelease reads these two: here it checks the installed release and not the new one.
        $release = @{ Version = $active.version }
        $repair = $true
        $package = Confirm-SignedRelease $retained
        # The clear-out ends by itself after 30 seconds.
        $cleared = Invoke-SetupProgram $package.Bun ($bunOptions + @((Join-Path $package.Engine 'delivery-cli.ts'),
            '--clear-old-versions', '--client-root', $clientRoot)) $null 60
        if ($cleared.Status -ne 0) { return "the clear-out stopped (exit $($cleared.Status)): $($cleared.Errors)" }
        return ([string]$cleared.Output).Trim()
    } catch { return "not cleared: $($_.Exception.Message)" }
}

function Assert-RoomForUpdate {
    if (-not @(Get-DisksShortOfRoom).Count) { return }
    $oldVersions = Clear-OldVersions
    $short = @(Get-DisksShortOfRoom)
    if (-not $short.Count) { return }
    $script:shortDrive = $short[0].Drive
    throw "An update needs $updateRoom bytes free, and there are $(@($short | ForEach-Object { $_.Words }) -join ' and '). Old versions: $oldVersions"
}

function Get-WindowsArchive {
    $path = Join-Path $workingDirectory 'mindy-windows.tgz'
    Invoke-GateRequest "$gate/-/mindy-$($release.Version)-windows.tgz" 256MB $path
    return $path
}

function Confirm-ArchiveEntries([string]$Archive) {
    $tar = Join-Path $system 'tar.exe'
    $list = Invoke-SetupProgram $tar @('-tzf', $Archive) $null 60
    $details = Invoke-SetupProgram $tar @('-tvzf', $Archive) $null 60
    if ($list.Status -ne 0 -or $details.Status -ne 0) { throw 'Windows could not read the setup archive' }
    $paths = @($list.Output.TrimEnd("`r", "`n") -split '\r?\n')
    $entries = @($details.Output.TrimEnd("`r", "`n") -split '\r?\n')
    if ($paths.Count -ne $entries.Count -or $paths.Count -gt 10000) { throw 'The setup archive entry list is invalid' }
    $seen = @{}
    $expandedBytes = 0L
    for ($i = 0; $i -lt $paths.Count; $i++) {
        $path = $paths[$i].TrimEnd('/')
        if ($path -cnotmatch '^package(?:/|$)' -or $path -match '[\\:~\x00-\x1f<>|?*"]' -or
            $path -match '(?:^|/)(?:\.{1,2}|(?:con|prn|aux|nul|com[1-9\u00B9\u00B2\u00B3]|lpt[1-9\u00B9\u00B2\u00B3])(?:\.[^/]*)?)(?:/|$)' -or
            $path -match '[ .](?:/|$)|//' -or $seen.ContainsKey($path) -or
            $entries[$i] -notmatch '^[-d]' -or -not $entries[$i].EndsWith(' ' + $paths[$i], [StringComparison]::Ordinal)) {
            throw 'The setup archive contains an unsafe path, duplicate or link'
        }
        $header = [regex]::Match($entries[$i], '^[-d][^ ]* +\d+ +\S+ +\S+ +(\d+) +')
        if (-not $header.Success) { throw 'The archive contains an unreadable file size' }
        $expandedBytes += [long]$header.Groups[1].Value
        if ($expandedBytes -gt 512MB) { throw 'The expanded Windows archive exceeds its size limit' }
        $seen[$path] = $true
    }
}

function Confirm-Inventory([string]$Root, $Inventory) {
    $expected = @{}
    foreach ($entry in $Inventory) {
        if ($entry.path -match '[\\:]|(?:^|/)\.{1,2}(?:/|$)|^/|//|/$' -or -not $entry.path -or
            $entry.fileDigest -cnotmatch '^sha256:[a-f0-9]{64}$' -or $expected.ContainsKey($entry.path)) {
            throw 'The signed inventory has an invalid path or digest'
        }
        $expected[$entry.path] = $entry
    }
    # Windows PowerShell 5.1 cannot list or open a path of 260 characters or more, and a kept release under a long
    # user folder name holds engine files past that. List, check and read them through the \\?\ prefix.
    $extendedRoot = '\\?\' + [IO.Path]::GetFullPath($Root).TrimEnd('\')
    $files = @(Get-ChildItem -LiteralPath $extendedRoot -Recurse -Force -File)
    if ($files.Count -ne $expected.Count) { throw 'The files in the package do not match the signed inventory' }
    foreach ($file in $files) {
        Assert-SetupPath $file.FullName
        $path = $file.FullName.Substring($extendedRoot.Length + 1).Replace('\', '/')
        $entry = $expected[$path]
        if (-not $entry -or $entry.path -cne $path -or $entry.sizeBytes -ne $file.Length -or
            (Get-InventoryFileDigest $file.FullName) -ine $entry.fileDigest.Substring(7)) {
            throw 'A file in the package does not match its signed inventory'
        }
    }
}

# Reads a file's SHA-256 with .NET, as the installed launcher does, so a \\?\ path opens.
function Get-InventoryFileDigest([string]$Path) {
    $stream = [IO.File]::Open($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read)
    $hasher = [Security.Cryptography.SHA256]::Create()
    try { return [BitConverter]::ToString($hasher.ComputeHash($stream)).Replace('-', '') }
    finally { $hasher.Dispose(); $stream.Dispose() }
}

function Expand-VerifiedArchive([string]$Archive) {
    $actual = (Get-FileHash -LiteralPath $Archive -Algorithm SHA512).Hash
    $expected = [BitConverter]::ToString([Convert]::FromBase64String($release.Integrity.Substring(7))).Replace('-', '')
    if ($actual -ine $expected) { throw 'The Windows archive SHA512 digest differs from the setup server integrity value' }
    Confirm-ArchiveEntries $Archive
    $unpacked = Join-Path $workingDirectory 'unpacked'
    [void][IO.Directory]::CreateDirectory($unpacked)
    $unpack = Invoke-SetupProgram (Join-Path $system 'tar.exe') @('-xzf', $Archive, '-C', $unpacked) $null 90
    if ($unpack.Status -ne 0) {
        # tar's own words, in every Windows language. They come last on its line, after any path.
        if (($unpack.Errors -split '\r?\n') -cmatch ': No space left on device\z') { $script:diskFull = $true }
        throw "Windows could not unpack the setup archive: $($unpack.Errors)"
    }
    return Join-Path $unpacked 'package\release'
}

function Confirm-SignedRelease([string]$Root) {
    $signaturePath = Join-Path $root 'release-signature.json'
    $key = Join-Path $PSScriptRoot '..\keys\mindy-release-signature.pem'
    $verified = Invoke-SetupProgram $openssl @('dgst', '-sha256', '-verify', $key, '-signature', (Join-Path $root 'release-signature.sig'), $signaturePath)
    if ($verified.Status -ne 0) { throw "The MINDy release signature did not verify: $($verified.Errors)" }
    $signature = Get-JsonFile $signaturePath
    $manifestPath = Join-Path $root 'release-manifest.json'
    if ($signature.manifestFileDigest -cnotmatch '^sha256:[a-f0-9]{64}$' -or
        (Get-FileHash -LiteralPath $manifestPath -Algorithm SHA256).Hash -ine $signature.manifestFileDigest.Substring(7)) {
        throw 'The MINDy release manifest differs from its signature'
    }
    $manifest = Get-JsonFile $manifestPath
    if ($manifest.version -cne $release.Version -or $signature.version -cne $release.Version) { throw 'The signed release has the wrong version' }
    $components = Join-Path $root 'components'
    $runtime = @($manifest.components | Where-Object { $_.componentId -ceq 'mindy-bun-runtime' })
    $engine = @($manifest.components | Where-Object { $_.componentId -ceq 'mindy-engine' })
    if ($runtime.Count -ne 1 -or $engine.Count -ne 1 -or $engine[0].representations.Count -ne 1) { throw 'The signed release has no unique runtime and engine' }
    $selected = @($runtime[0].representations | Where-Object {
        $_.representationId -ceq "mindy-bun-runtime-windows-$chip-v1"
    })
    if ($selected.Count -ne 1 -or $selected[0].inventory.Count -ne 1 -or
        $selected[0].inventory[0].path -cne "windows-$chip/bun.exe" -or $selected[0].inventory[0].executable -ne $true) {
        throw 'The signed release has no unique native Windows runtime'
    }
    $runtimeEntries = @($runtime[0].representations | ForEach-Object { $_.inventory })
    Confirm-Inventory (Join-Path $components 'mindy-bun-runtime') $runtimeEntries
    Confirm-Inventory (Join-Path $components 'mindy-engine') $engine[0].representations[0].inventory
    $bun = Join-Path $components "mindy-bun-runtime\windows-$chip\bun.exe"
    if (-not [IO.File]::Exists($bun)) { throw 'The signed release has no Bun for the native Windows processor' }
    if ($repair -and $signature.manifestDigest -cne $active.manifestDigest) { throw 'The retained Windows release differs from the active selection' }
    return @{ Bun = $bun; Engine = (Join-Path $components 'mindy-engine\mindy-install'); Signature = $signaturePath; ManifestDigest = $signature.manifestDigest }
}

function Confirm-ReleasePackage([string]$Archive) {
    $root = Expand-VerifiedArchive $Archive
    Confirm-SignedRelease $root
}

function Read-SetupChildResult($Result, [string]$Stage) {
    $detail = "$($Result.Errors) $($Result.Output)".Trim()
    if ($Result.Status -ne 0) {
        # Read only in the engine's diagnostic line. It takes paths out of that line, and a Windows name can't hold the colon.
        foreach ($line in ([string]$Result.Errors -split '\r?\n')) {
            if (-not $line.StartsWith('{"diagnostic":', [StringComparison]::Ordinal)) { continue }
            try { $diagnostic = (ConvertFrom-Json -InputObject $line).diagnostic } catch { continue }
            if ($diagnostic -is [string] -and $diagnostic.Contains('ENOSPC: no space left on device, ')) { $script:diskFull = $true }
        }
        # Only the engine's first line says why it stopped. It can also say that MINDy can't use this disk, as mindy-setup.sh reads it.
        $why = ([string]$Result.Errors -split '\r?\n')[0]
        if (@($repeatedRefusals | Where-Object { $why.Contains($_) }).Count -or
            ($why.StartsWith('{"code":"CAPABILITY_UNSUPPORTED",', [StringComparison]::Ordinal) -and
                $Result.Errors.Contains('"providerId":"filesystem.probe-v1"'))) { $script:sameStepCanHelp = $false }
        throw "${Stage} stopped (exit $($Result.Status)): $detail"
    }
    if (-not ([string]$Result.Output).Trim()) { throw "$Stage exited 0 without producing its result. $detail" }
    try { return ConvertFrom-Json -InputObject $Result.Output }
    catch { throw "$Stage returned an invalid result. $detail" }
}

function Confirm-InstalledRelease($Package, [string]$SelectionDigest, [string[]]$Harnesses) {
    $final = Get-ActiveSelection
    if (-not $final) { throw 'The active Windows release receipt is missing after setup' }
    if ($final.version -cne $release.Version -or $final.manifestDigest -cne $Package.ManifestDigest -or
        $final.selectionDigest -cne $SelectionDigest -or (Compare-Object @($final.harnesses) @($Harnesses) -CaseSensitive)) {
        throw 'The active Windows release receipt does not match the verified release and apps selected by setup'
    }
    Confirm-HomeSelection
    $verified = Read-SetupChildResult (Invoke-SetupProgram $Package.Bun ($bunOptions + @(
        (Join-Path $Package.Engine 'delivery-cli.ts'), '--verify-windows-install', '--client-root', $clientRoot)) $null 45) 'Windows install verification'
    if ($verified.status -cne 'windows-install-verified' -or $verified.selectionDigest -cne $final.selectionDigest -or
        $verified.manifestDigest -cne $final.manifestDigest) {
        throw 'The verified Windows home install record and active release receipt do not agree'
    }
    Confirm-ConfidentialSetupStorage $clientRoot $homeState -Create
}

function Get-EnrollmentPipeEvidence([byte[]]$Bytes) {
    $hash = [Security.Cryptography.SHA256]::Create()
    try {
        $characters = [Text.Encoding]::UTF8.GetString($Bytes)
        $line = $characters -replace '^\uFEFF|[\r\n]+$', ''
        return @{
            sha256 = ($hash.ComputeHash($Bytes) | ForEach-Object { $_.ToString('x2') }) -join ''
            length = $Bytes.Length; bom = $characters.Contains([string][char]0xfeff)
            cr = $Bytes -contains 13; lf = $Bytes -contains 10
            surroundingSpace = $line -match '^[ \t]|[ \t]$'
        }
    } finally { $hash.Dispose() }
}

function Add-EnrollmentPipeEvidence([string]$Output, [hashtable]$Evidence) {
    if (-not $Output -or $Output.Length -gt 2048) { return }
    try { $report = ConvertFrom-Json -InputObject $Output }
    catch { return } # An interrupted child may have no complete private reply.
    $received = $report.received
    if ($received.sha256 -is [string] -and $received.sha256 -cmatch '^[a-f0-9]{64}\z' -and
        ($received.length -is [int] -or $received.length -is [long]) -and $received.length -ge 0 -and $received.length -le 4097 -and
        $received.bom -is [bool] -and $received.cr -is [bool] -and $received.lf -is [bool] -and $received.surroundingSpace -is [bool]) {
        $Evidence.received = @{
            sha256 = $received.sha256; length = $received.length; bom = $received.bom
            cr = $received.cr; lf = $received.lf; surroundingSpace = $received.surroundingSpace
        }
    }
    $verification = $report.verification
    if ($verification.keySha256 -is [string] -and $verification.keySha256 -cmatch '^[a-f0-9]{64}\z' -and
        $verification.result -is [string] -and $verification.result -cin @('true', 'false', 'threw', 'not-run')) {
        $Evidence.verification = @{ keySha256 = $verification.keySha256; result = $verification.result }
        if ($verification.result -ceq 'threw' -and $verification.errorName -is [string] -and
            $verification.errorName -cmatch '^[A-Za-z][A-Za-z0-9]{0,31}\z') {
            $Evidence.verification.errorName = $verification.errorName
        }
    }
}

# Whether a first install had begun in the mindy folder, so that this try finishes it beside whatever the person has put
# there since. Two records say so, and setup begins neither in a folder with something of theirs: its own sign, and the
# verifier record, which takes the sign's place as soon as the access code is saved. A .mindy folder alone says nothing.
function Test-SetupBegan {
    try {
        $sign = Join-Path $clientRoot '.mindy\setup-began.txt'
        if ([IO.File]::Exists($sign)) {
            Assert-PrivateSetupEntry $sign
            # It names its folder, so a copy of it in another one says nothing there.
            if ([IO.File]::ReadAllText($sign) -ceq $clientRoot) { return $true }
        }
        $path = Join-Path $clientRoot '.mindy\update-verifier.json'
        if (-not [IO.File]::Exists($path)) { return $false }
        Assert-PrivateSetupEntry $path
        $verifier = Get-JsonFile $path 32KB
        return $verifier.platform -ceq 'win32' -and $verifier.subjectId -ceq $code.Split('.')[0]
    } catch { return $false }
}

# Whether the file with the sign's name is setup's to replace or remove: a sign for this or another folder, or one that a
# power cut left empty or zeroed. Anything else there is the person's and stays.
function Test-SetupSign([string]$Sign) {
    if (-not [IO.File]::Exists($Sign)) { return $false }
    if ((New-Object IO.FileInfo $Sign).Length -gt 4KB) { return $false }
    return [IO.File]::ReadAllText($Sign).Trim([char]0) -cmatch '\A(?:[^\r\n]+[\\/]mindy)?\z'
}

# Setup's own sign, for a mindy folder that isn't there or has nothing of the person's. It is written through to the disk
# in setup's own folder and then goes into place in one move, with the folders that aren't there yet. So a cut leaves the
# whole sign, or a folder that is as it was. Another program, such as a virus scanner, can hold a new file for a moment,
# so the move is tried for two seconds. When the sign can't be written, setup goes on without it.
function Save-SetupBegan {
    try {
        $made = Join-Path $scratch 'mindy'
        $madeState = Join-Path $made '.mindy'
        $madeSign = Join-Path $madeState 'setup-began.txt'
        New-PrivateSetupDirectory $made
        New-PrivateSetupDirectory $madeState
        $bytes = (New-Object Text.UTF8Encoding $false).GetBytes($clientRoot)
        $stream = [IO.File]::Create($madeSign)
        try { $stream.Write($bytes, 0, $bytes.Length); $stream.Flush($true) }
        finally { $stream.Dispose() }
        $state = Join-Path $clientRoot '.mindy'
        for ($try = 1; ; $try++) {
            try {
                if (-not [IO.Directory]::Exists($clientRoot)) { [IO.Directory]::Move($made, $clientRoot) }
                elseif (-not [IO.Directory]::Exists($state)) { [IO.Directory]::Move($madeState, $state) }
                else {
                    $sign = Join-Path $state 'setup-began.txt'
                    if (Test-SetupSign $sign) { [IO.File]::Delete($sign) }
                    [IO.File]::Move($madeSign, $sign)
                }
                break
            } catch {
                if ($try -ge 10) { throw }
                Start-Sleep -Milliseconds 200
            }
        }
    } catch { }
}

function Invoke-ReleaseSetup($Package, [string]$Archive, $Apps, [string]$Transition) {
    $entry = Join-Path $Package.Engine 'delivery-credential-cli.ts'
    $enrolArgs = $bunOptions + @($entry, 'bootstrap-with-code',
        '--membership-code-on-stdin', '--client-root', $clientRoot)
    foreach ($id in ($Apps.Keys | Sort-Object)) { $enrolArgs += @('--harness', $id) }
    $script:enrollmentEvidence = @{ engineSha256 = (Get-FileHash -LiteralPath $entry -Algorithm SHA256).Hash.ToLowerInvariant() }
    $bytes = [Text.Encoding]::ASCII.GetBytes($code + "`n")
    try {
        $script:enrollmentEvidence.sent = Get-EnrollmentPipeEvidence $bytes
        $enrol = Invoke-SetupProgram $Package.Bun $enrolArgs $bytes 45 -EnrollmentEvidence
    }
    finally { [Array]::Clear($bytes, 0, $bytes.Length) }
    if ($enrol.Status -ne 0) {
        Add-EnrollmentPipeEvidence $enrol.Output $script:enrollmentEvidence
        $enrol.Output = ''
    }
    $enrollment = Read-SetupChildResult $enrol 'Credential enrollment'
    if ($enrollment.status -cne 'private-access-ready') { throw 'Credential enrollment did not confirm private access' }
    $verifierPath = Join-Path $clientRoot '.mindy\update-verifier.json'
    Assert-PrivateSetupEntry $verifierPath
    $verifier = Get-JsonFile $verifierPath
    if ($verifier.platform -cne 'win32' -or $verifier.subjectId -cne $code.Split('.')[0] -or -not $verifier.harnessIds -or
        (Compare-Object @($verifier.harnessIds) @($Apps.Keys) -CaseSensitive)) {
        throw 'Credential enrollment did not leave the expected Windows verifier record'
    }
    # The verifier record says from here on that setup had begun in this folder.
    # Not removed, the sign stops this try: an older version would refuse it, and only after the switch.
    $sign = Join-Path $clientRoot '.mindy\setup-began.txt'
    if (Test-SetupSign $sign) { [IO.File]::Delete($sign) }
    $script:step = 'activating Build With MINDy'
    $operation = 'mindy-setup-' + [Guid]::NewGuid().ToString('N')
    $deliveryArgs = $bunOptions + @((Join-Path $Package.Engine 'delivery-cli.ts'),
        '--release-signature', $Package.Signature, '--release-package', $Archive,
        '--operation-id', $operation, '--action', $Transition,
        '--client-root', $clientRoot)
    foreach ($id in $Apps.Keys) { $deliveryArgs += @("--windows-$id-path", $Apps[$id]) }
    $delivery = Invoke-SetupProgram $Package.Bun $deliveryArgs $null 320
    # A chosen repair that brings a newer version keeps setup's general words.
    if ($action -ne 'repair') { Read-CodexHooksStop $delivery $(if ($action -eq 'update') { 'update' } else { 'setup' }) }
    $receipt = Read-SetupChildResult $delivery 'Release activation'
    if ($receipt.format -cne 'mindy.delivery-execution-receipt.v1' -or $receipt.operationId -cne $operation -or
        $receipt.manifestDigest -cne $Package.ManifestDigest -or $receipt.selectionDigest -cnotmatch '^sha256:[a-f0-9]{64}$') {
        throw 'Release activation did not return the receipt for this setup'
    }
    $script:codexHooks = $receipt.codexHooks
    $script:step = 'checking that Build With MINDy is installed'
    Confirm-InstalledRelease $Package $receipt.selectionDigest @($Apps.Keys)
}

# Whether an error of setup's own says that the disk is full. PowerShell wraps it, and its words change with Windows'
# language, so only Windows' two numbers for a full disk (112 and 39) are read.
function Test-DiskFullError([Exception]$Failure) {
    for (; $Failure; $Failure = $Failure.InnerException) {
        if ($Failure -is [IO.IOException] -and $Failure.HResult -in 0x80070070, 0x80070027) { return $true }
    }
    return $false
}

function Protect-StopReason([string]$Text) {
    if ($Text.Length -gt 32768) { $Text = $Text.Substring(0, 32768) }
    $Text = $Text -replace '[\p{Cf}\x00-\x08\x0b\x0c\x0e-\x1f\x7f]', ''
    if ($code) {
        foreach ($secret in @($code, $code.Split('.')[1])) {
            $wrapped = ($secret.ToCharArray() | ForEach-Object { [regex]::Escape($_.ToString()) }) -join '\s*'
            $Text = $Text -replace $wrapped, '[code removed]'
        }
    }
    $Text = $Text -replace $codePattern, '[code removed]'
    # The path of the person's hooks.json, whole and as what is left of it after an apostrophe in a folder's name.
    if ($Text -cmatch 'MINDY_CODEX_HOOKS_FILE_') {
        $Text = $Text -creplace '"hooksFile":"(?:[^"\\]|\\.)*"', '"hooksFile":"[path removed]"'
        $Text = $Text -creplace "('outside-MINDY'|\[path\])(?:[^""\\]|\\.)*", '$1'
    }
    # Keep the diagnostic around a path without keeping drive, UNC or Git Bash paths.
    $pathStart = '(?:file:///|[\\/]{2}\?[\\/])?(?:[a-z](?::|%3a)(?:[\\/]|%5c|%2f)|[\\/]{2}[^\s\\/]+[\\/]|(?<![\w/])/[a-z]/)'
    # A mark in Clients' Secret looks like an end until we see the real closing mark.
    foreach ($folder in @($clientRoot, $setupHome)) {
        if ($folder -and $folder.Contains("'")) { $pathStart = [regex]::Escape($folder) + '|' + $pathStart }
    }
    $start = [regex]('(?i)(?<quote>["'']?)(?:' + $pathStart + ')')
    $result = New-Object System.Text.StringBuilder
    $offset = 0
    while (($hit = $start.Match($Text, $offset)).Success) {
        $quote = $hit.Groups['quote'].Value
        [void]$result.Append($Text.Substring($offset, $hit.Index - $offset)).Append($quote).Append('[path removed]')
        $begin = $hit.Index + $hit.Length
        $end = $begin
        $closing = -1
        $fallback = -1
        while ($end -lt $Text.Length -and $Text[$end] -notmatch '[:<>|\r\n"]') {
            $mark = $Text[$end]
            if ($mark -eq '/' -or $mark -eq '\') { $fallback = -1 }
            if ($mark -eq "'") {
                $before = $Text[$end - 1]
                $after = if ($end + 1 -lt $Text.Length) { $Text[$end + 1] } else { '' }
                if ($before -match '[\s(]' -and $after -match '\S' -and ($closing -ge 0 -or !$quote)) { break }
                if ($quote -eq "'" -and $before -match '\S' -and $after -match '^($|[\s,;:.)])') { $closing = $end }
                if ($fallback -lt 0 -and !($before -match '\w' -and $after -match '\w')) { $fallback = $end }
            }
            $end++
        }
        if ($quote -eq '"' -and $end -lt $Text.Length -and $Text[$end] -eq '"') { $closing = $end }
        if ($closing -ge 0) { $offset = $closing }
        elseif ($fallback -ge 0) { $offset = $fallback }
        else { $offset = $end }
    }
    $Text = $result.Append($Text.Substring($offset)).ToString()
    $Text = ($Text -replace '[\x00-\x1f\x7f]+', ' ' -replace '\s+', ' ').Trim()
    if ($Text.Length -gt 1500) { return $Text.Substring(0, 1500) }
    return $Text
}

function Save-SetupStop([string]$Folder, [string]$Cause) {
    New-PrivateSetupDirectory $homeState
    $notes = Join-Path $homeState $Folder
    Confirm-ConfidentialSetupDirectory $notes -Create -Restore
    $note = Join-Path $notes ('windows-setup-' + [Guid]::NewGuid().ToString('N') + '.txt')
    [IO.File]::WriteAllLines($note, @("Windows $windowsVersion ($chip)", $step, $Cause))
    return $note
}

function Get-MindyReportsState([string]$HomeDir) {
    if (-not $HomeDir) { return 'untrusted' }
    try {
        if (-not ([IO.File]::GetAttributes($HomeDir) -band [IO.FileAttributes]::Directory)) { return 'untrusted' }
        $dir = Join-Path $HomeDir '.mindy' -ErrorAction Stop
        try { $dirAttr = [IO.File]::GetAttributes($dir) }
        catch [IO.FileNotFoundException], [IO.DirectoryNotFoundException] { return 'absent' }
        if (($dirAttr -band [IO.FileAttributes]::ReparsePoint) -or -not ($dirAttr -band [IO.FileAttributes]::Directory)) { return 'untrusted' }
        $path = Join-Path $dir 'reports.json' -ErrorAction Stop
        try { $attr = [IO.File]::GetAttributes($path) }
        catch [IO.FileNotFoundException], [IO.DirectoryNotFoundException] { return 'absent' }
        if ($attr -band ([IO.FileAttributes]::ReparsePoint -bor [IO.FileAttributes]::Directory)) { return 'untrusted' }
        $item = Get-Item -LiteralPath $path -Force -ErrorAction Stop
        if ($item.PSIsContainer -or $item.LinkType -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $item.Length -gt 4096) { return 'untrusted' }
        $bytes = [IO.File]::ReadAllBytes($item.FullName)
        if ($bytes.Length -gt 4096) { return 'untrusted' }
        if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) { return 'untrusted' }
        $raw = (New-Object Text.UTF8Encoding ($false, $true)).GetString($bytes)
        # ConvertFrom-Json can unwrap singleton arrays and collapse duplicate properties.
        if ($raw -cnotmatch '\A[ \t\r\n]*\{[ \t\r\n]*"off"[ \t\r\n]*:[ \t\r\n]*(true|false)[ \t\r\n]*\}[ \t\r\n]*\z') { return 'untrusted' }
        $parsed = ConvertFrom-Json -InputObject $raw -ErrorAction Stop
        if ($parsed -isnot [PSCustomObject]) { return 'untrusted' }
        $properties = @($parsed.PSObject.Properties)
        if ($properties.Count -ne 1 -or $properties[0].Name -cne 'off' -or $properties[0].Value -isnot [bool]) { return 'untrusted' }
        if ($parsed.off) { return 'off' }
        return 'on'
    } catch { return 'untrusted' }
}

function Test-MindyReportsOff([string]$HomeDir) {
    $state = Get-MindyReportsState $HomeDir
    return ($state -cne 'absent' -and $state -cne 'on')
}

function Test-MindyReportsSetOff([string]$HomeDir) {
    return (Get-MindyReportsState $HomeDir) -ceq 'off'
}

function Send-SetupStop([string]$Cause) {
    $homeDir = if ($homeState) { [IO.Path]::GetDirectoryName($homeState) } else { [Environment]::GetFolderPath('UserProfile') }
    if (Test-MindyReportsOff $homeDir) { $script:reportsOff = $true; return $false }
    if (-not $code) { return $false }
    $id = 'windows-setup-' + [Guid]::NewGuid().ToString('N')
    $diagnostic = "Windows $windowsVersion ($chip). $Cause"
    $body = @{
        report = 'mindy-setup-stop/v1'; reportId = $id; membershipNumber = $code.Split('.')[0];
        step = $step; reason = $diagnostic; stopNote = ''; mindyVersion = $release.Version;
        app = $(if ($app -eq 'claude-code') { 'Claude Code' } else { 'Codex' });
        platform = 'Windows'; windowsVersion = $windowsVersion; nativeArchitecture = $chip;
        stoppedAt = [DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ')
    } | ConvertTo-Json -Compress
    try {
        $answer = ConvertFrom-Json -InputObject (Invoke-GateRequest "$gate/setup-stops" 64KB '' $body)
        return ($answer.received -is [bool] -and $answer.received)
    } catch {
        # The server answers a report with 403 only for a code it never issued.
        if ($_.Exception.Message -clike 'Setup server returned HTTP 403*') { $script:sameStepCanHelp = $false }
        return $false
    }
}

# Setup entry
# The preflight only reads, so Codex on Windows starts it with no Git openssl.exe; every other run names it first.
$openssl = if ($args.Count -and $args[0] -notlike '--*') { $args[0] } else { '' }
$app = 'claude-code'
$session = ''
$action = ''
$preflight = $false
$versionPattern = '^(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)(?:-[A-Za-z0-9][A-Za-z0-9.-]{0,31})?\z'
$code = $null
$enrollmentEvidence = $null
$release = @{ Version = '' }
$windowsVersion = 'unknown'
$chip = 'unknown'
$scratch = $null
$appProbeErrors = @{}
$codexWas = $null
# The engine's one word about our Codex hooks. None: this version doesn't bring them, or MINDy isn't in Codex.
$codexHooks = $null
$hooksStop = $null
$hooksMoment = ''
$hooksFile = $null
$diskFull = $false
$shortDrive = ''
$reportsOff = $false
$sameStepCanHelp = $true
$stopMessage = $messages.Home
$step = 'checking the Windows home folder'
try {
    for ($index = $(if ($openssl) { 1 } else { 0 }); $index -lt $args.Count; $index++) {
        switch -CaseSensitive ($args[$index]) {
            '--app' { $index++; $app = $args[$index] }
            '--session-id' { $index++; $session = $args[$index] }
            '--chosen-action' { $index++; $action = $args[$index] }
            '--preflight' { $preflight = $true }
            '--code-from-chat' { }
            '--claude-local' { $env:MINDY_CLAUDE_LOCAL = '1' }
            default { throw 'Invalid Windows setup option' }
        }
    }
    if ($app -cnotin @('claude-code', 'codex') -or $action -cnotin @('', 'repair', 'update', 'add-app') -or
        (($openssl -or -not $preflight) -and
            ($openssl -notmatch '^[A-Za-z]:[\\/]' -or [IO.Path]::GetFileName($openssl) -ine 'openssl.exe'))) { throw 'Invalid Windows setup arguments' }
    . (Join-Path $PSScriptRoot 'private-install.ps1')
    $system = [Environment]::GetFolderPath('System')
    $powerShell = Join-Path $system 'WindowsPowerShell\v1.0\powershell.exe'
    $setupHome = Get-SetupProfile
    $clientRoot = Join-Path $setupHome 'mindy'
    $homeState = Join-Path $setupHome '.mindy'
    $workingDirectory = $setupHome
    $windows = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $windowsVersion = "$($windows.CurrentMajorVersionNumber).$($windows.CurrentMinorVersionNumber).$($windows.CurrentBuildNumber).$($windows.UBR)"
    $step = 'checking the native Windows processor'
    $stopMessage = $messages.Chip
    $chip = Get-NativeChip
    $step = 'checking the TimeSaver registration'
    $stopMessage = $messages.Capture
    $null = Get-CaptureRegistration
    $step = 'checking the installed release'
    $stopMessage = $messages.Setup
    $active = Get-ActiveSelection
    if ($preflight -or ($active -and -not $action)) {
        if (-not $active) { Write-Output 'BWM_INSTALL_READY' }
        else {
            $homeSelectionMatches = $true
            try {
                Confirm-HomeSelection
                Confirm-ConfidentialSetupStorage $clientRoot $homeState -Restore
            } catch { $homeSelectionMatches = $false }
            # No engine has asked Codex whether the click is still to come, so with a version that brings our hooks nothing is said about it.
            $installedLines = @('BWM_ALREADY_INSTALLED') + @(if ($app -eq 'codex' -and $active.materializedReleaseDir -and
                [IO.File]::Exists((Join-Path $active.materializedReleaseDir 'components\mindy-engine\mindy-install\codex-hooks-lay.ts'))) { $codexHooksNeedNothing })
            if (-not $homeSelectionMatches) {
                $installedLines | ForEach-Object { Write-Output $_ }
                Write-Output 'Would you like us to check for an update, repair MINDy, or add it to another app?'
            } elseif ($active.harnesses -contains $app) {
                $installedLines | ForEach-Object { Write-Output $_ }
                Write-Output 'MINDy is already installed.' 'Would you like us to check for an update, repair MINDy, or add it to another app?'
            } else {
                Write-Output 'BWM_ADD_APP' 'MINDy is installed on this computer, but it has not been added to this app yet. Would you like us to add it now?'
            }
        }
        exit 0
    }
    if ($action -and -not $active) { throw 'No active release exists for the chosen setup step' }
    if ($action -ne 'repair') {
        $step = 'checking the private folders it needs on this PC'
        $stopMessage = $messages.PrivateFolders
        if (-not $active) { Repair-LegacySetupStopState $homeState }
        Confirm-ConfidentialSetupStorage $clientRoot $homeState -Restore
    }
    if (-not $session) { $session = if ($app -eq 'claude-code') { $env:CLAUDE_CODE_SESSION_ID } else { $env:CODEX_THREAD_ID } }
    if (-not $session -and $app -eq 'claude-code') { $session = $env:CLAUDE_SESSION_ID }
    $step = 'reading the access code'
    $stopMessage = $messages.Chat
    $code = Get-SetupCode
    if (-not $code) {
        $stopMessage = if ($action) { $messages.ChosenCode } else { $messages.Code }
        throw 'No access code is available for this setup'
    }
    $step = 'preparing private setup space'
    $stopMessage = $messages.Scratch
    New-PrivateSetupDirectory $homeState
    $lockPath = Join-Path $homeState 'setup.lock'
    Assert-SetupPath $lockPath
    $lock = [IO.File]::Open($lockPath, 'OpenOrCreate', 'ReadWrite', 'None')
    $scratch = Join-Path $homeState ('.setup-' + [Guid]::NewGuid().ToString('N'))
    New-PrivateSetupDirectory $scratch -Strict
    $workingDirectory = $scratch
    $bunConfig = Join-Path $workingDirectory 'bunfig.toml'
    [IO.File]::WriteAllText($bunConfig, '')
    $bunOptions = @('--no-env-file', '--no-install', "--config=$bunConfig")
    $step = 'checking the setup server'
    $stopMessage = $messages.Setup
    $release = Get-GateRelease
    $sameVersion = $active -and $active.version -ceq $release.Version
    $claudeUpdate = $app -eq 'claude-code' -and $action -eq 'update'
    $claudeRepairUpdate = $app -eq 'claude-code' -and $action -eq 'repair' -and $active -and -not $sameVersion
    $repair = $sameVersion -and ($action -eq 'repair' -or $action -eq 'update')
    $apps = @{}
    if (-not $repair) {
        $step = 'checking which apps are on this PC'
        $stopMessage = $messages.Apps
        $apps = Get-SetupApps
        if (-not $apps.ContainsKey($app)) { throw "The requested Windows app did not pass its setup probes: $($appProbeErrors[$app])" }
        if ($active) { Assert-EnrolledApps $apps }
    }
    if ($sameVersion -and $action -eq 'add-app' -and
        -not @($apps.Keys | Where-Object { $_ -notin $active.harnesses }).Count) { $repair = $true }
    if ($repair) {
        $step = 'verifying the retained Windows release'
        $stopMessage = $messages.Trust
        $package = Confirm-SignedRelease (Get-RetainedRelease)
    } else {
        # Never for a first install, an app added to the version in use, or a chosen repair, whatever it brings.
        if ($active -and -not $sameVersion -and $action -ne 'repair') {
            $step = 'checking the free space for the update'
            $stopMessage = $messages.Setup
            Assert-RoomForUpdate
        }
        # Read before the update starts, because it always leaves Build With MINDy on in Codex.
        $codexWas = Get-CodexSwitch
        $step = 'downloading the Windows release'
        $stopMessage = $messages.Setup
        $archive = Get-WindowsArchive
        $step = 'verifying the Windows release'
        $stopMessage = $messages.Trust
        $package = Confirm-ReleasePackage $archive
    }
    $step = 'preparing the private install folder'
    $stopMessage = $messages.Setup
    if (-not $active) {
        $began = $false
        if ([IO.Directory]::Exists($clientRoot)) {
            Assert-PrivateSetupEntry $clientRoot
            $began = Test-SetupBegan
            # A version from before it could finish beside the person's own files refuses them only after the switch.
            if ((Get-ChildItem -LiteralPath $clientRoot -Force | Where-Object { $_.Name -cne '.mindy' } | Select-Object -First 1) -and
                -not ($began -and [IO.File]::ReadAllText((Join-Path $package.Engine 'delivery-cli.ts')).Contains('assertFirstInstallFilesSafe'))) {
                throw 'The intended install folder contains existing work without a MINDy activation record'
            }
        }
        if (-not $began) { Save-SetupBegan }
    }
    New-PrivateSetupDirectory $clientRoot
    if ($action -eq 'repair') {
        $step = 'checking the private folders it needs on this PC'
        $stopMessage = $messages.PrivateFolders
        Confirm-ConfidentialSetupStorage $clientRoot $homeState -Create -Restore
        $stopMessage = $messages.Setup
    }
    $routeApps = $null
    if ($repair) {
        # The last file that a setup lays. When it is missing, the setup before this one was cut off.
        $wasLaid = [IO.File]::Exists((Join-Path $homeState 'bin\windows-launcher.json'))
        # The engine's repair asks the person's Codex which hooks it sees, when this version brings ours. Without a Codex
        # that answers, the repair goes on. The apps found here are the ones that the mindy command looks for below.
        $found = $null
        if ('codex' -cin @($active.harnesses) -and [IO.File]::Exists((Join-Path $package.Engine 'codex-hooks-lay.ts'))) {
            $step = 'checking which apps are on this PC'
            try { $found = Get-SetupApps } catch { }
        }
        $env:MINDY_SETUP_CODEX = [string]$(if ($found) { $found['codex'] })
        $step = 'repairing the installed release'
        $result = Invoke-SetupProgram $package.Bun ($bunOptions + @((Join-Path $package.Engine 'delivery-cli.ts'),
            '--repair-install-record', '--client-root', $clientRoot)) $null 180
        Read-CodexHooksStop $result 'repair'
        $repairResult = Read-SetupChildResult $result 'Release repair'
        if ($repairResult.status -cne 'install-record-repaired') { throw 'Release repair did not confirm its result' }
        $codexHooks = $repairResult.codexHooks
        $step = 'checking that Build With MINDy is installed'
        Confirm-InstalledRelease $package $active.selectionDigest $active.harnesses
        # A version from before it could finish this never says so, and its missing command is never started.
        $routeApps = if ($repairResult.appsNotAdded) { Complete-AddingToApps $package $found } else { $found }
    } else {
        $transition = if ($active) { 'update' } else { 'install' }
        # A chosen repair with a newer version out: a release that has the command first puts the installed one right.
        $putBackCli = Join-Path $package.Engine 'delivery-cli.ts'
        if ($action -eq 'repair' -and [IO.File]::Exists($putBackCli) -and
            [IO.File]::ReadAllText($putBackCli).Contains('--put-back-installed-release')) {
            $step = 'repairing the installed release'
            $result = Invoke-SetupProgram $package.Bun ($bunOptions + @($putBackCli,
                '--put-back-installed-release', '--client-root', $clientRoot)) $null 180
            $putBackResult = Read-SetupChildResult $result 'Release repair'
            if ($putBackResult.status -cne 'installed-release-checked') { throw 'Release repair did not confirm its result' }
        }
        $step = 'saving the access code'
        Invoke-ReleaseSetup $package $archive $apps $transition
    }
    $step = 'checking that mindy opens your work'
    $stopMessage = $messages.Setup
    . (Join-Path $package.Engine 'windows\user-path.ps1')
    if (-not $routeApps) { $routeApps = if ($repair) { Get-SetupApps } else { $apps } }
    Start-MindyWindowsRoute $homeState $clientRoot $scratch $routeApps
    if (($apps.ContainsKey('claude-code')) -or ($repair -and 'claude-code' -cin @($active.harnesses))) {
        try {
            $statusLineResult = Invoke-SetupProgram $powerShell @('-NoLogo', '-NoProfile', '-NonInteractive',
                '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $homeState 'bin\installed-launcher.ps1'), '--setup-status-line') $null 20
            $statusLineWarning = $statusLineResult.Status -ne 0 -or $statusLineResult.Output.Trim()
        } catch { $statusLineWarning = $true }
    }
    Complete-MindyWindowsRoute
    if ($statusLineWarning) {
        Write-Output "Sorry, I couldn't add MINDy's status line. I'll carry on with setup. You can ask me to add it any time."
    }
    # A person whose commands were all stopped turned Build With MINDy off to get here, so a repair ends with how to turn it on.
    $turnOnAgain = if ($app -eq 'codex') { "If you turned Build With MINDy off before this repair, turn it on again now: in the ChatGPT app, click your account name at the bottom left, then Settings, then Plugins, and switch on Build With MINDy. MINDy's safety check runs only while it is on." }
        elseif ($env:CLAUDE_CODE_ENTRYPOINT -ceq 'cli') { "If you turned Build With MINDy off before this repair, turn it on again now: type /plugin and press Enter, press the right arrow to go to Installed, choose Show disabled and press Enter, then choose Build With MINDy and press Enter, and choose Enable plugin and press Enter. Press Esc. MINDy's safety check runs only while it is on." }
        else { "If you turned Build With MINDy off before this repair, turn it on again now: click Plugins, then Show all, and click Enable beside Build With MINDy. MINDy's safety check runs only while it is on." }
    $onlyFiles = $false
    # A repair that finished an update which was cut off ends as that update would have, for the apps that MINDy is in. A
    # version from before it could say so ends as a repair.
    if ($repair -and $action -ne 'add-app' -and ($repairResult.finishedUpdate -or $repairResult.appsNotAdded -ceq 'update')) {
        $repair = $sameVersion = $false
        $claudeRepairUpdate = $app -eq 'claude-code' -and $action -eq 'repair'
        # With nothing to finish in the apps, nothing has turned MINDy on there.
        $onlyFiles = -not $repairResult.appsNotAdded
        if ($action -ne 'repair') { $turnOnAgain = $turnOnAgain.Replace('before this repair', 'before this update') }
        $apps = @{}
        foreach ($id in $active.harnesses) { $apps[$id] = $routeApps[$id] }
    }
    # When setup read that it was off and has switched it on, this takes the place of that line.
    $switchedOnAgain = @(if ($codexWas -eq $false -and (Get-CodexSwitch)) { 'Build With MINDy was switched off in the ChatGPT app and Codex. Setup has switched it on again. If the ChatGPT app still shows it as off, quit the app completely (press Ctrl+Q) and open it again. If you want it off, click your account name at the bottom left of the ChatGPT app, then Settings, then Plugins.' })
    # An update in Claude that finished a first install ends as a new install does, and names the apps that MINDy is in now.
    $namedApps = @($apps.Keys)
    $finishedInstall = $claudeUpdate -and $repair -and (-not $wasLaid -or $repairResult.appsNotAdded -ceq 'first-install')
    if ($finishedInstall) {
        $namedApps = @(foreach ($id in $active.harnesses) {
            if ($repairResult.appsNotAdded -or ($routeApps.ContainsKey($id) -and (Test-AppHasMindy $id $routeApps[$id]))) { $id }
        })
        $finishedInstall = $namedApps.Count -gt 0
    }
    $messageReader = Join-Path $package.Engine 'team-replies.ts'
    function Show-MemberMessageNotice {
        if (($finishedInstall -or (-not $active -and -not $repair) -or ($active -and -not $sameVersion)) -and [IO.File]::Exists($messageReader) -and
            [IO.File]::ReadAllText($messageReader).Contains('MEMBER_MESSAGES_URL')) {
            Write-Output "Now and then Team MINDy may show you a short message when you start a MINDy session, about MINDy or your membership."
        }
    }
    if ($repair -and -not $finishedInstall) {
        if ($claudeUpdate) { Write-Output 'MINDy is already up to date.' }
        elseif ($action -eq 'repair') {
            Write-Output 'I repaired the MINDy files and install record on this computer. MINDy is up to date.'
            Write-Output $turnOnAgain
        }
        else { Write-Output "The latest version of MINDy is installed." }
    } elseif ($finishedInstall -or -not ($claudeUpdate -or $claudeRepairUpdate)) {
        Write-Output 'Build With MINDy is now in a folder called mindy in your home folder.'
        $names = @(foreach ($id in ($namedApps | Sort-Object)) {
            if ($id -eq 'claude-code') { 'Claude Code' }
            elseif ($app -eq 'codex' -and $env:CODEX_INTERNAL_ORIGINATOR_OVERRIDE -like '*ChatGPT*') { 'ChatGPT' }
            else { 'Codex' }
        }) -join ' and '
        Write-Output "I set up MINDy for $names."
        if ($finishedInstall -or -not $active) { Show-MemberMessageNotice }
        $switchedOnAgain | ForEach-Object { Write-Output $_ }
    }
    # Claude keeps running the plugin copy it loaded until it quits, so a Claude update says to quit it fully.
    $quitClaudeFully = @(
        'Now quit Claude fully, so it loads the current MINDy.',
        'In the Claude app, click the three lines at the top left, then File, then Exit.',
        'In PowerShell or Command Prompt, type /exit in every Claude Code session that was open before this update.',
        'Then open Claude again in your MINDy folder and start a new chat.')
    # Only a member whose update also set up Codex hears about its chats.
    $closeCodexChats = @(if ($apps.ContainsKey('codex')) { 'Close any Codex chats you opened before this update, then start a new one.' }) + $switchedOnAgain
    if ($claudeRepairUpdate) {
        Write-Output 'I repaired MINDy by updating it to the latest release.'
        Show-MemberMessageNotice
        if ($onlyFiles) { Write-Output $turnOnAgain }
        $quitClaudeFully | ForEach-Object { Write-Output $_ }
        $closeCodexChats | ForEach-Object { Write-Output $_ }
    } elseif ($claudeUpdate -and -not $finishedInstall) {
        if (-not $sameVersion) {
            Write-Output 'I updated MINDy.'
            Show-MemberMessageNotice
            if ($onlyFiles) { Write-Output $turnOnAgain }
            $quitClaudeFully | ForEach-Object { Write-Output $_ }
            $closeCodexChats | ForEach-Object { Write-Output $_ }
        }
    } elseif (-not $repair -and $active -and -not $sameVersion) {
        # Only in the ChatGPT app and Codex: a Claude repair that updates ends above, and its update turns the plugin on.
        if (($action -eq 'repair' -or $onlyFiles) -and -not $switchedOnAgain) { Write-Output $turnOnAgain }
        Write-Output 'I updated MINDy. Close any chats you opened before this update, then start a new session in the app you set up.'
        Show-MemberMessageNotice
        # An update that registered Claude too changed the copy Claude has loaded.
        if ($apps.ContainsKey('claude-code')) { $quitClaudeFully | ForEach-Object { Write-Output $_ } }
    } elseif ($action -eq 'repair') { Write-Output 'Then start a new session in the app you set up.' }
    else { Write-Output 'Start a new session in the app you set up.' }
    if ($homeState -and (Test-MindyReportsSetOff ([IO.Path]::GetDirectoryName($homeState)))) {
        Write-Output (ConvertTo-MindyAppWords 'Build With MINDy reports are still off, as you set them before. To send them again, type /myreportson.')
    }
    Write-Output "A window opened before mindy was added won't find it. Open a new PowerShell or Command Prompt window, type mindy and press Enter."
    # The last lines of every finished step in the ChatGPT app and Codex, the same as in mindy-setup.sh and the skill. The
    # sentence about the safety check goes by the engine's word: with nothing left to switch on, nothing is said. When
    # Codex lists no hook of ours, one sentence takes the place of both, the app's first line and the terminal's last.
    $notListed = $codexHooks -ceq 'not-listed'
    $notKnown = $codexHooks -ceq 'unknown'
    $toSwitchOn = $codexHooks -and $codexHooks -cnotin @('trusted', 'switched-off', 'not-listed')
    $inTerminal = -not $env:CODEX_INTERNAL_ORIGINATOR_OVERRIDE
    if ($app -eq 'codex') {
        Write-Output 'If you are in the ChatGPT app:'
        # Every update of a version without our lines switches the safety check off again.
        if (-not $codexHooks) { Write-Output 'MINDy''s safety check works in the ChatGPT app only after you switch it on, and each update switches it off again. To switch it on, click your account name at the bottom left of the app, then Settings. Type hook in the search box and click Hooks. If Build With MINDy says "need review", click it, then Trust all. The app warns that hooks may be unsafe. The ones listed there are MINDy''s own.' }
        elseif ($toSwitchOn) { Write-Output 'MINDy''s safety check works in the ChatGPT app only after you switch it on. You do this once, and it stays on when MINDy updates. Click your account name at the bottom left of the app, then Settings. Type hook in the search box and click Hooks. If User config says "need review", click it. MINDy''s own hooks are listed there. If you''ve added hooks of your own, they''re in the same list, so check you''re happy with those too. Then click Trust all. The app warns that hooks may be unsafe.' }
        elseif ($notListed -and -not $inTerminal) { Write-Output 'MINDy''s safety check isn''t on in the ChatGPT app or Codex, so MINDy won''t check commands there. They don''t list MINDy''s hooks. If this computer belongs to a company, its rules may allow only the company''s own hooks, and the person who looks after it can tell you. For other help, open https://install.mindy.build/help' }
        Write-Output 'Click Plugins in the sidebar, then click the round-arrows button beside Search plugins. Next, look at the top left of the app: if it says ChatGPT, click it and choose Codex. Then click New chat and type $mindysetup'
        Write-Output 'In other apps, start a new chat and type $mindysetup'
        # Codex in a terminal asks by itself. The ChatGPT app names itself, and never reads this.
        # When Codex didn't say whether the click was made already, it may not ask.
        if ($notListed -and $inTerminal) { Write-Output 'MINDy''s safety check isn''t on in the ChatGPT app or Codex, so MINDy won''t check commands there. They don''t list MINDy''s hooks. If this computer belongs to a company, its rules may allow only the company''s own hooks, and the person who looks after it can tell you. For other help, open https://install.mindy.build/help' }
        elseif ($notKnown -and $inTerminal) { Write-Output 'If Codex says "Hooks need review" the next time you type codex, choose "Trust all and continue". You do this once, and it stays on when MINDy updates. If you''ve added hooks or plugins of your own, choose "Review hooks" instead, check you''re happy with those too, then press t to trust them all and Esc to close the list.' }
        elseif ($toSwitchOn -and $inTerminal) { Write-Output 'The next time you type codex, it says "Hooks need review". Choose "Trust all and continue". You do this once, and it stays on when MINDy updates. If you''ve added hooks or plugins of your own, choose "Review hooks" instead, check you''re happy with those too, then press t to trust them all and Esc to close the list.' }
    } elseif ($codexHooks -and (-not $repair -or $finishedInstall)) {
        # In Claude the skill says the safety-check sentence, so it is told which one.
        Write-Output $(if ($notListed) { $codexHooksNotListed } elseif ($toSwitchOn) { $codexHooksToSwitchOn } else { $codexHooksNeedNothing })
    }
    exit 0
} catch {
    $routeConflict = $_.Exception.Message -ceq 'MINDY_WINDOWS_COMMAND_CONFLICT'
    if (Test-DiskFullError $_.Exception) { $diskFull = $true }
    $cause = Protect-StopReason $(if ($routeConflict) { 'A different mindy command already takes precedence in a fresh Windows shell' } else { $_.Exception.Message })
    if ($mindyPathTransaction) {
        try { Stop-MindyWindowsRoute }
        catch { $cause += ' The Windows search path change could not be restored during setup' }
    }
    if (-not $cause) { $cause = 'Windows setup stopped without an error message' }
    if ($step -eq 'saving the access code' -and $enrollmentEvidence) {
        $proof = ' enrollment=' + (ConvertTo-Json -InputObject $enrollmentEvidence -Depth 4 -Compress)
        $cause = $cause.Substring(0, [Math]::Min($cause.Length, 1500 - $proof.Length)) + $proof
    }
    if ($preflight -and $step -eq 'checking the TimeSaver registration') { Write-Output 'BWM_TIMESAVER_FIRST' }
    # Wait for the receipt so the stop can put it before the next step (decision 4838892).
    if (-not $preflight) {
        $note = $null
        # The download and its unpacked files can hold the room that the note needs. Their folder stays, because
        # Get-CodexSwitch runs a program in it below.
        if ($scratch) {
            try { [IO.File]::Delete((Join-Path $scratch 'mindy-windows.tgz')) } catch { }
            try { [IO.Directory]::Delete((Join-Path $scratch 'unpacked'), $true) } catch { }
        }
        if ($homeState) {
            try { $note = Save-SetupStop 'setup-stops' $cause }
            catch {
                if (Test-DiskFullError $_.Exception) { $diskFull = $true }
                $noteFailure = Protect-StopReason $_.Exception.Message
                $cause += " The setup stop note could not be saved: $noteFailure"
                try { $note = Save-SetupStop 'setup-stop-fallback' $cause }
                catch {
                    if (Test-DiskFullError $_.Exception) { $diskFull = $true }
                    $cause += ' The private fallback for the setup stop note could not be saved either.'
                }
            }
        }
        $received = Send-SetupStop $cause
        # Someone repairing an installed MINDy may have turned Build With MINDy off, and /bwmteam with it.
        $chosenRepair = $active -and $action -eq 'repair'
        if ($note) {
            try { [IO.File]::AppendAllText($note, "received=$received" + [Environment]::NewLine) }
            catch {
                if (Test-DiskFullError $_.Exception) { $diskFull = $true }
                $noteFailure = Protect-StopReason $_.Exception.Message
                try { $null = Save-SetupStop 'setup-stop-fallback' "$cause The setup stop receipt could not be written to its note: $noteFailure. received=$received" }
                catch { if (Test-DiskFullError $_.Exception) { $diskFull = $true } } # The original note already has the reason.
            }
        }
        $receipt = if (-not $code) { '' } elseif ($received) { "We've been sent the details." } elseif ($reportsOff) { "Your reports are off, so we don't have the details." } else { "We couldn't confirm that the details reached us." }
        $again = if ($action) { '/install-bwm and choose the same step again' } else { '/install-bwm with your access code to try again' }
        # With no access code nothing was sent, so being online has nothing to do with it.
        if ($reportsOff) {
            $tryAgain = "Type $again, please."
        } else {
            $tryAgain = if ($received -or -not $code) { "Type $again, please." } else { "Please check that you're online, then type $again." }
        }
        $reportsOffTell = if ($chosenRepair) { 'To tell us, type /mindyteam or go to https://install.mindy.build/help' }
            elseif ($active) { 'To tell us, type /bwmteam or go to https://install.mindy.build/help' }
            else { 'To tell us, ask in the BWM group or go to https://install.mindy.build/help' }
        if ($hooksStop) { $stopMessage = Get-CodexHooksStopWords $receipt }
        elseif (($diskFull -or $shortDrive) -and -not $routeConflict) {
            $help = if ($active) { 'open your MINDy folder and type /bwmteam.' } else { 'ask in the BWM group.' }
            $help = if ($reportsOff) { $reportsOffTell } elseif ($chosenRepair) { "If you'd like help, type /mindyteam and tell us what happened." } else { "If you'd like help, $help" }
            $opening = if ($shortDrive) { 'Sorry, setup stopped before updating MINDy.', "An update needs about 1 GB of free space on $shortDrive, and there isn't enough." }
                       else { "Sorry, setup stopped while $step.", "There's no space left on this computer." }
            $stopMessage = @($opening + $receipt +
                'Free up some space first.', $tryAgain, $help).Where({ $_ }) -join ' '
        } elseif ($stopMessage -eq $messages.PrivateFolders) {
            $help = if ($active) { 'Type /bwmteam and tell us what happened.' } else { 'Tell the BWM group what happened.' }
            if ($chosenRepair) { $help = "If you'd like help, type /mindyteam and tell us what happened." }
            if ($reportsOff) { $help = "$receipt $reportsOffTell".Trim() }
            $stopMessage = $stopMessage -f $help
        } elseif ($code) {
            if (-not $received -and -not $reportsOff -and $stopMessage -eq $messages.NotActive) { $stopMessage = $messages.NotActiveUnsent }
            $help = if ($active) { 'open your MINDy folder and type /bwmteam.' } else { 'ask in the BWM group.' }
            if ($chosenRepair) { $help = 'type /mindyteam.' }
            if ($stopMessage -eq $messages.Setup) {
                $next = if ($reportsOff) { $reportsOffTell }
                        elseif ($chosenRepair -and $received) { "If you'd like help, type /mindyteam and tell us what happened." }
                        elseif ($chosenRepair) { 'Type /mindyteam and tell us which step stopped and what you saw.' }
                        elseif ($received) { "If you'd like help, $help" }
                        elseif ($active) { 'Open your MINDy folder and type /bwmteam. Tell us which step stopped and what you saw.' }
                        else { 'Tell the BWM group which step stopped and what you saw.' }
                if ($routeConflict) {
                    $team = if ($chosenRepair) { '/mindyteam' } else { '/bwmteam' }
                    $stopMessage = "Sorry, setup found another command called mindy that opens first. MINDy is installed and you can open your work from the app you set up. $receipt If you want to open your work by typing mindy, rename or move the other command, then type /install-bwm with your access code and choose repair. If you need help with the other command, type $team and tell us what happened."
                } else {
                    # Only an update says to try again, and only when that can help.
                    if ($action -eq 'update' -and $sameStepCanHelp) { $next = "$tryAgain $next" }
                    $stopMessage = "Sorry, setup stopped while $step. $receipt $next"
                }
            } else {
                $stopMessage = $stopMessage -f $receipt, $help
            }
        }
    }
    Write-Output (ConvertTo-MindyAppWords $stopMessage)
    # After the stop's own words, so that reading the switch never holds them back.
    if ($codexWas -eq $false -and (Get-CodexSwitch)) { Write-Output 'Build With MINDy was switched off in the ChatGPT app and Codex. It is switched on now. If your commands are being stopped, switch it off again: click your account name at the bottom left of the ChatGPT app, then Settings, then Plugins. If it already shows as off there, quit the ChatGPT app completely (press Ctrl+Q), open it again and look once more.' }
    exit 1
} finally {
    $code = $null
    if ($mindyPathTransaction) {
        try { Stop-MindyWindowsRoute } catch { }
    }
    if ($lock) { $lock.Dispose() }
    if ($scratch -and [IO.Directory]::Exists($scratch)) {
        try { [IO.Directory]::Delete($scratch, $true) } catch { }
    }
}
