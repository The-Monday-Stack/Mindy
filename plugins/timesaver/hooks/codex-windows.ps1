param(
    [ValidateSet('SessionStart', 'PreCompact', 'Command', 'Remove')][string]$Mode,
    [string]$Request,
    [string]$Plugin,
    [string]$Entries,
    [string]$InputText
)
$ProgressPreference = 'SilentlyContinue'
$ErrorActionPreference = 'Stop'
$command = $Mode -eq 'Command'
$removing = $Mode -eq 'Remove'
$hasEntries = $PSBoundParameters.ContainsKey('Entries')
if ($hasEntries -and -not $command) { return 1 }
if ($PSBoundParameters.ContainsKey('InputText')) {
    if (-not $command -or $hasEntries) { return 1 }
    try {
        $textRequest = ConvertFrom-Json -InputObject $Request
        if ($textRequest.args -isnot [array] -or $null -ne $textRequest.PSObject.Properties['stdin'] -or
            $null -ne $textRequest.PSObject.Properties['stdinJson']) { return 1 }
        $Request = ConvertTo-Json -InputObject @{ args = $textRequest.args; stdin = $InputText } -Compress
    } catch { return 1 }
}
$localMode = $command -or $removing
if ($localMode) {
    $entry = [IO.Path]::Combine($Plugin, 'hooks\codex-windows.ts')
} else {
    $entry = [IO.Path]::Combine($env:PLUGIN_ROOT, 'hooks\codex-windows.ts')
}
# TimeSaver's commands start with $ in the ChatGPT app and Codex: the same app check and command names as
# scripts\shown-commands.ts. No message this launcher shows names Claude, so it needs no sentence rule.
function Show-Commands([string]$text) {
    if (@('desktop', 'claude-desktop', 'claude-app') -contains $env:CLAUDE_CODE_ENTRYPOINT -or $env:CLAUDECODE -or $env:CLAUDE_CODE_SESSION_ID) { return $text }
    if (-not ($env:CODEX_THREAD_ID -or $env:CODEX_SESSION_ID -or $env:CODEX_INTERNAL_ORIGINATOR_OVERRIDE -or $env:CODEX_CLI_PATH -or $env:CODEX_SANDBOX -or ($env:PLUGIN_ROOT -and -not $env:CLAUDE_PROJECT_DIR))) { return $text }
    return [regex]::Replace($text, '(?<![A-Za-z0-9_.:/~-])/(?=(?:install-mts|mindyend|mindyhelp|mindyload|mindysave|mindysearch|mindyteam|timesaver-off|timesaver-on|timesaver-remove|timesaver-reports-off|timesaver-reports-on)(?![A-Za-z0-9_/-]))', '$$')
}
# Bun may be unavailable. Read only a fixed diagnostic as data.
function Write-LauncherError([string]$message) {
    $bytes = [Text.Encoding]::UTF8.GetBytes((Show-Commands $message) + "`n")
    [Console]::OpenStandardError().Write($bytes, 0, $bytes.Length)
}
function Get-LauncherMessage([string]$Name) {
    $pattern = '(?m)^const ' + $Name + ' = "([^"\r\n]+)";\r?$'
    return [regex]::Match([IO.File]::ReadAllText($entry), $pattern).Groups[1].Value
}
function Write-LauncherDiagnostic([string]$Name) {
    Write-LauncherError (Get-LauncherMessage $Name)
}
function Write-SessionStartDiagnostic([string]$Name) {
    $bytes = [Text.Encoding]::UTF8.GetBytes((Show-Commands (Get-LauncherMessage $Name)) + " Tell the person this in one line.`n")
    [Console]::OpenStandardOutput().Write($bytes, 0, $bytes.Length)
}
function Get-LiteralAttributes([string]$path) {
    try { return [IO.File]::GetAttributes($path) }
    catch [IO.FileNotFoundException], [IO.DirectoryNotFoundException] { return $null }
}
function Assert-UnlinkedFolders([string]$path) {
    for ($folder = $path; $folder; $folder = [IO.Path]::GetDirectoryName($folder)) {
        $attributes = Get-LiteralAttributes $folder
        if ($null -ne $attributes -and
            (($attributes -band [IO.FileAttributes]::ReparsePoint) -or
            -not ($attributes -band [IO.FileAttributes]::Directory))) { throw 'Unsafe folder' }
    }
}
function Read-RemovalRecord([string]$name) {
    $path = [IO.Path]::Combine($state, $name)
    $attributes = Get-LiteralAttributes $path
    if ($null -eq $attributes) { return $null }
    if ($attributes -band ([IO.FileAttributes]::Directory -bor [IO.FileAttributes]::ReparsePoint)) { throw 'Unsafe removal record' }
    $json = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8).Trim()
    if (-not $json.StartsWith('{') -or -not $json.EndsWith('}')) { throw 'Invalid removal record' }
    return ConvertFrom-Json -InputObject $json
}
function Stop-UnfinishedRemoval($record, [string]$kind) {
    $message = $record.help.$kind
    if ($message -is [string] -and $message) { Write-LauncherError $message }
    else { Write-LauncherDiagnostic 'REMOVAL_NOT_CONFIRMED' }
    return 1
}
function Test-WithinFolder([string]$path, [string]$folder) {
    $root = [IO.Path]::GetFullPath($folder).TrimEnd('\', '/')
    return $path.Equals($root, [StringComparison]::OrdinalIgnoreCase) -or
        $path.StartsWith($root + '\', [StringComparison]::OrdinalIgnoreCase)
}
$homeFolder = $env:HOME
if (-not $homeFolder) { $homeFolder = $env:USERPROFILE }
if (-not $homeFolder) {
    if ($Mode -eq 'PreCompact') { return 0 }
    Write-LauncherDiagnostic 'HOME_MISSING'
    return 1
}
$state = $env:MTS_STATE_ROOT
if (-not $state) {
    if (-not $env:USERPROFILE) {
        if ($localMode) { Write-LauncherDiagnostic 'SETUP_MISSING'; return 1 }
        return 0
    }
    $state = [IO.Path]::Combine($env:USERPROFILE, '.timesaver')
}
$state = [IO.Path]::GetFullPath($state)
$bun = [IO.Path]::Combine($state, 'bin\bun.exe')
$hasBun = [IO.File]::Exists($bun) -and
    -not ([IO.File]::GetAttributes($bun) -band ([IO.FileAttributes]::Directory -bor [IO.FileAttributes]::ReparsePoint))

# Only removal can inspect a completed removal record or use a native Bun on PATH.
$askingChoice = $false
if ($removing -or ($command -and $Request.Contains('timesaver-install/runtime/remove.ts'))) {
    try { $parsed = ConvertFrom-Json -InputObject $Request }
    catch { return 1 }
    $askingChoice = $command -and $parsed.args -is [array] -and $parsed.args.Count -eq 2 -and
        $parsed.args[0] -ceq 'timesaver-install/runtime/remove.ts' -and $parsed.args[1] -ceq 'choice'
    if ($askingChoice -and $hasEntries) { return 1 }
    if ($removing -and ($parsed.args -isnot [array] -or $parsed.args.Count -ne 1 -or
        $parsed.args[0] -isnot [string] -or $parsed.args[0] -cnotin @('keep', 'delete'))) { return 1 }
    if ($null -ne $parsed.PSObject.Properties['stdin'] -and ($askingChoice -or $removing)) { return 1 }
}
$install = $null
$kept = $null
$cleanupOnly = $false
if ($removing -or $askingChoice) {
    try {
        Assert-UnlinkedFolders $state
        $transaction = Read-RemovalRecord 'remove-transaction.json'
        if ($null -ne $transaction) { return (Stop-UnfinishedRemoval $transaction 'failed') }
        $removed = Read-RemovalRecord 'removed.json'
        if ($null -ne $removed -and ($removed.removed -isnot [bool] -or -not $removed.removed -or
            ($null -ne $removed.PSObject.Properties['incomplete'] -and
            ($removed.incomplete -isnot [bool] -or $removed.incomplete)))) {
            if (($removed.removed -is [bool] -and -not $removed.removed) -or
                ($removed.incomplete -is [bool] -and $removed.incomplete)) {
                return (Stop-UnfinishedRemoval $removed 'cleanup')
            }
            Write-LauncherDiagnostic 'REMOVAL_NOT_CONFIRMED'
            return 1
        }
        $install = Read-RemovalRecord 'install-state.json'
        if ($null -eq $install -and $null -ne $removed) {
            $alternate = $null
            if ($removing -and -not $hasBun) {
                $alternate = Get-Command bun.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
            }
            if ($askingChoice -or (-not $hasBun -and -not $alternate)) {
                [Console]::WriteLine((Get-LauncherMessage 'ALREADY_REMOVED'))
                return 0
            }
            if ($alternate) { $bun = $alternate.Path; $hasBun = $true }
            $kept = Read-RemovalRecord 'kept-saves.json'
            $cleanupOnly = $true
        } elseif ($removing -and $null -eq $install) {
            Write-LauncherDiagnostic 'SETUP_MISSING'
            return 1
        }
    } catch {
        Write-LauncherDiagnostic 'REMOVAL_PREFLIGHT'
        return 1
    }
}
if (-not $hasBun) {
    if ($Mode -eq 'SessionStart' -and
        $null -ne (Get-LiteralAttributes ([IO.Path]::Combine($state, 'install-state.json'))) -and
        $null -eq (Get-LiteralAttributes ([IO.Path]::Combine($state, 'removed.json'))) -and
        $null -eq (Get-LiteralAttributes ([IO.Path]::Combine($state, 'remove-transaction.json')))) {
        Write-SessionStartDiagnostic 'SETUP_MISSING'
    }
    if ($localMode) { Write-LauncherDiagnostic 'SETUP_MISSING'; return 1 }
    return 0
}

$info = New-Object System.Diagnostics.ProcessStartInfo
$info.UseShellExecute = $false
$info.Arguments = '"' + $entry + '" ' + $Mode
$parentEnvironment = [System.Environment]::GetEnvironmentVariables('Process')
[string[]]$names = $parentEnvironment.psbase.Keys
# The first spelling in ordinal order wins, independent of the source's enumeration order.
[Array]::Sort($names, [StringComparer]::Ordinal)
$inherited = [System.Collections.Generic.Dictionary[string,string]]::new([StringComparer]::OrdinalIgnoreCase)
foreach ($name in $names) {
    if (-not $inherited.ContainsKey($name)) { $inherited.Add($name, $parentEnvironment[$name]) }
}
# .NET caches the dictionary before copying the parent. The first read can fail
# on a case-only pair, leaving a partial copy. Clear the cache before filling it.
try { $null = $info.EnvironmentVariables } catch {}
$childEnvironment = $info.EnvironmentVariables
$childEnvironment.Clear()
foreach ($variable in $inherited.GetEnumerator()) { $childEnvironment.Add($variable.Key, $variable.Value) }
$childEnvironment['HOME'] = $homeFolder
$childEnvironment['MTS_STATE_ROOT'] = $state
$childEnvironment['BUN_RUNTIME_TRANSPILER_CACHE_PATH'] = '0'
$quiet = $Mode -eq 'PreCompact'
$info.RedirectStandardOutput = $quiet -or $removing
$info.RedirectStandardError = $quiet -or $removing
# Hooks keep the native stdin handle. Commands get the request and any entries as UTF-8 bytes.
$info.RedirectStandardInput = $localMode
$process = New-Object System.Diagnostics.Process
$temporaryFolder = $null
$temporaryBun = $null
$started = $false
$removalOutput = $null
$removalErrors = $null
try {
    if ($removing) {
        # Windows locks a running executable. Put this copy outside every managed
        # tree, and keep it until the foreground wrapper and engine have exited.
        $tempRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\', '/')
        $workingDirectory = [IO.Path]::GetFullPath([Environment]::CurrentDirectory).TrimEnd('\', '/')
        Assert-UnlinkedFolders $tempRoot
        foreach ($root in @($state, $Plugin, $install.contentRoot, $kept.contentRoot,
            $env:MTS_CONTENT_ROOT, [IO.Path]::Combine($homeFolder, 'timesaver'))) {
            if ($root -and ((Test-WithinFolder $tempRoot $root) -or (Test-WithinFolder $workingDirectory $root))) {
                throw 'Unsafe removal folder'
            }
        }
        $temporaryFolder = [IO.Directory]::CreateDirectory([IO.Path]::Combine($tempRoot, 'mts-remove-' + [Guid]::NewGuid())).FullName
        $temporaryBun = [IO.Path]::Combine($temporaryFolder, 'bun.exe')
        [IO.File]::Copy($bun, $temporaryBun)
        $bun = $temporaryBun
        $childEnvironment['MTS_CODEX_REMOVAL_CLEANUP_ONLY'] = [string][int]$cleanupOnly
    }
    $info.FileName = $bun
    $process.StartInfo = $info
    $started = $process.Start()
    if (-not $started) {
        if ($removing) { throw 'Removal process did not start' }
        if ($localMode) { return 1 }
        return 0
    }
    if ($removing) {
        # Collect both streams while the child runs. PowerShell owns the output
        # sent to Codex after the child and its plugin cleanup have finished.
        $removalOutput = New-Object IO.MemoryStream
        $removalErrors = New-Object IO.MemoryStream
        $stdout = $process.StandardOutput.BaseStream.CopyToAsync($removalOutput)
        $stderr = $process.StandardError.BaseStream.CopyToAsync($removalErrors)
    }
    if ($localMode) {
        $inputStream = $process.StandardInput.BaseStream
        try {
            if ($hasEntries) { $Request += "`n" + $Entries }
            $bytes = [Text.Encoding]::UTF8.GetBytes($Request)
            $inputStream.Write($bytes, 0, $bytes.Length)
        } finally { $inputStream.Close() }
    }
    if ($quiet) {
        $stdout = $process.StandardOutput.BaseStream.CopyToAsync([IO.Stream]::Null)
        $stderr = $process.StandardError.BaseStream.CopyToAsync([IO.Stream]::Null)
    }
    $process.WaitForExit()
    if ($quiet -or $removing) {
        [void]$stdout.GetAwaiter().GetResult()
        [void]$stderr.GetAwaiter().GetResult()
        if ($quiet) { return 0 }
        $removalOutput.WriteTo([Console]::OpenStandardOutput())
        $removalErrors.WriteTo([Console]::OpenStandardError())
    }
    return $process.ExitCode
} catch {
    if (-not $removing -or $started) { throw }
    Write-LauncherDiagnostic 'REMOVAL_PREFLIGHT'
    return 1
} finally {
    if ($removing -and $started -and -not $process.HasExited) { $process.WaitForExit() }
    $process.Dispose()
    if ($removalOutput) { $removalOutput.Dispose() }
    if ($removalErrors) { $removalErrors.Dispose() }
    try {
        if ($temporaryBun) { [IO.File]::Delete($temporaryBun) }
        if ($temporaryFolder) { [IO.Directory]::Delete($temporaryFolder) }
    } catch {
        # The disposable copy may still be locked. Keep the removal's result.
    }
}
