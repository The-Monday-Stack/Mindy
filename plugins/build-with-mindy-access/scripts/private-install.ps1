# A private DACL is supplied to CreateDirectory, so the first child inherits it.
function Assert-SetupPath([string]$Path) {
    for ($item = [IO.Path]::GetFullPath($Path); $item; $item = [IO.Path]::GetDirectoryName($item)) {
        try { $attributes = [IO.File]::GetAttributes($item) }
        catch [IO.FileNotFoundException] { continue }
        catch [IO.DirectoryNotFoundException] { continue }
        if ($attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'MINDy setup path contains a reparse point' }
    }
}

function Get-SetupOwnerSid {
    [Security.Principal.WindowsIdentity]::GetCurrent().User
}

function Get-LocalCodexSandboxSid {
    if (-not (Get-Variable -Name localCodexSandboxSid -Scope Script -ErrorAction SilentlyContinue)) {
        $script:localCodexSandboxSid = $null
        try {
            $group = Get-LocalGroup -Name 'CodexSandboxUsers' -ErrorAction Stop
            $members = @(Get-LocalGroupMember -SID $group.SID -ErrorAction Stop | ForEach-Object { $_.SID.Value })
            $offline = (Get-LocalUser -Name 'CodexSandboxOffline' -ErrorAction Stop).SID.Value
            $online = (Get-LocalUser -Name 'CodexSandboxOnline' -ErrorAction Stop).SID.Value
            if ($members.Count -eq 2 -and $offline -in $members -and $online -in $members) {
                $script:localCodexSandboxSid = $group.SID.Value
            }
        } catch { }
    }
    return $script:localCodexSandboxSid
}

function Get-ConfidentialSetupDirectories([string]$ClientRoot, [string]$HomeState) {
    Join-Path $ClientRoot 'MY-MIND\MY-PERCEPTION\SECURITY'
    Join-Path $HomeState 'runtime-scratch\MY-MIND\MY-SYSTEM\state\security-sessions'
    Join-Path $HomeState 'setup-stops'
}

function Test-SetupPathWithin([string]$Path, [string]$Root) {
    $rootPath = [IO.Path]::GetFullPath($Root)
    return $Path.Equals($rootPath, [StringComparison]::OrdinalIgnoreCase) -or
        $Path.StartsWith($rootPath + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)
}

function Get-SetupProfilePath {
    [Environment]::GetFolderPath('UserProfile')
}

function Get-SetupPrivacyPolicy([string]$Path) {
    $profile = Get-SetupProfilePath
    if ($profile) {
        $absolute = [IO.Path]::GetFullPath($Path).TrimEnd([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)
        $client = Join-Path $profile 'mindy'
        $state = Join-Path $profile '.mindy'
        foreach ($directory in (Get-ConfidentialSetupDirectories $client $state)) {
            if (Test-SetupPathWithin $absolute $directory) { return 'Confidential' }
        }
        if ((Test-SetupPathWithin $absolute $client) -or (Test-SetupPathWithin $absolute $state)) { return 'Install' }
    }
    return 'Strict'
}

function Assert-SetupAcl($Acl, [string]$Owner, [bool]$Directory, [string]$Policy, [bool]$RequireProtection = $true) {
    $actualOwner = $Acl.GetOwner([Security.Principal.SecurityIdentifier]).Value
    # Elevation can give new entries the built-in Administrators owner.
    # Ownership does not permit any additional grant in the access list.
    if ($actualOwner -ne $Owner -and -not ($Policy -in 'Confidential', 'Repair' -and $actualOwner -eq 'S-1-5-32-544')) {
        throw 'MINDy setup location is owned by another account'
    }
    $ownerFullAccess = $false
    $systemFullAccess = $false
    foreach ($entry in $Acl.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier])) {
        if ($entry.AccessControlType -ne 'Allow') { continue }
        $sid = $entry.IdentityReference.Value
        $fullAccess = ($entry.FileSystemRights -band [Security.AccessControl.FileSystemRights]::FullControl) -eq [Security.AccessControl.FileSystemRights]::FullControl -and
            -not ($entry.PropagationFlags -band [Security.AccessControl.PropagationFlags]::InheritOnly) -and
            (-not $Directory -or ($entry.InheritanceFlags -band 3) -eq 3)
        if ($sid -eq $Owner) {
            $ownerFullAccess = $ownerFullAccess -or $fullAccess
        } elseif ($Policy -in 'Confidential', 'Repair' -and $sid -eq 'S-1-5-18') {
            $systemFullAccess = $systemFullAccess -or $fullAccess
        } elseif ($Policy -in 'Install', 'Repair' -and [int]$entry.FileSystemRights -eq 0x001200A9 -and
            $entry.PropagationFlags -eq 'None' -and
            (($Directory -and [int]$entry.InheritanceFlags -eq 3) -or
             (-not $Directory -and $entry.IsInherited -and [int]$entry.InheritanceFlags -eq 0)) -and
            $sid -eq (Get-LocalCodexSandboxSid)) {
            continue
        } else {
            throw 'MINDy setup location grants access to another account'
        }
    }
    if (-not $ownerFullAccess) { throw 'MINDy setup location does not grant the account access to its own files' }
    if ($Policy -eq 'Confidential' -and (-not $systemFullAccess -or ($Directory -and $RequireProtection -and -not $Acl.AreAccessRulesProtected))) {
        throw 'MINDy setup location grants access to another account'
    }
}

function Assert-PrivateSetupEntry([string]$Path, [switch]$Confidential, [switch]$Strict) {
    Assert-SetupPath $Path
    $policy = if ($Confidential) { 'Confidential' } elseif ($Strict) { 'Strict' } else { Get-SetupPrivacyPolicy $Path }
    $identity = Get-SetupOwnerSid
    $acl = Get-Acl -LiteralPath $Path
    Assert-SetupAcl $acl $identity.Value ([IO.Directory]::Exists($Path)) $policy
}

function New-SetupAccessList($Identity, [bool]$Directory, [bool]$Confidential) {
    $acl = if ($Directory) { New-Object Security.AccessControl.DirectorySecurity } else { New-Object Security.AccessControl.FileSecurity }
    $acl.SetOwner($Identity)
    $acl.SetAccessRuleProtection($true, $false)
    $inheritance = if ($Directory) { 'ContainerInherit,ObjectInherit' } else { 'None' }
    $acl.AddAccessRule((New-Object Security.AccessControl.FileSystemAccessRule($Identity, 'FullControl', $inheritance, 'None', 'Allow')))
    if ($Confidential) {
        $system = New-Object Security.Principal.SecurityIdentifier('S-1-5-18')
        $acl.AddAccessRule((New-Object Security.AccessControl.FileSystemAccessRule($system, 'FullControl', $inheritance, 'None', 'Allow')))
    }
    return $acl
}

function New-SetupDirectoryWithAccessList([string]$Path, $Identity, [bool]$Confidential) {
    [void][IO.Directory]::CreateDirectory($Path, (New-SetupAccessList $Identity $true $Confidential))
}

function Set-ConfidentialSetupAccessList([string]$Path, $Identity, [bool]$Directory) {
    # The .NET calls persist only the access rules and owner set by New-SetupAccessList.
    $acl = New-SetupAccessList $Identity $Directory $true
    if ($Directory) {
        [IO.Directory]::SetAccessControl($Path, $acl)
    } else {
        [IO.File]::SetAccessControl($Path, $acl)
    }
}

function Set-InstallSetupAccessList([string]$Path, $Identity) {
    # The access list New-PrivateSetupDirectory gives a new install folder: the account alone, not inherited.
    [IO.Directory]::SetAccessControl($Path, (New-SetupAccessList $Identity $true $false))
}

function Initialize-SetupDirectory([string]$Path, [bool]$Confidential) {
    if ($Confidential) {
        # The .NET Framework overload applies its ACL to every missing component.
        # Create the parents separately so they inherit from their own parent.
        $parent = [IO.Path]::GetDirectoryName([IO.Path]::GetFullPath($Path))
        if (-not [IO.Directory]::Exists($parent)) {
            [void][IO.Directory]::CreateDirectory($parent)
        }
        Assert-SetupPath $Path
    }
    New-SetupDirectoryWithAccessList $Path (Get-SetupOwnerSid) $Confidential
}

function New-PrivateSetupDirectory([string]$Path, [switch]$Confidential, [switch]$Strict) {
    Assert-SetupPath $Path
    $Confidential = $Confidential -or (-not $Strict -and (Get-SetupPrivacyPolicy $Path) -eq 'Confidential')
    if (-not [IO.Directory]::Exists($Path)) {
        Initialize-SetupDirectory $Path $Confidential
    }
    Assert-PrivateSetupEntry $Path -Confidential:$Confidential -Strict:$Strict
    if (-not [IO.Directory]::Exists($Path)) { throw 'MINDy setup location is not a directory' }
}

function Assert-ConfidentialSetupFileIfPresent([string]$Path) {
    try { $attributes = [IO.File]::GetAttributes($Path) }
    catch [IO.FileNotFoundException] { return }
    catch [IO.DirectoryNotFoundException] { return }
    Assert-PrivateSetupEntry $Path -Confidential
    if ($attributes -band [IO.FileAttributes]::Directory) { throw 'MINDy setup location is not a file' }
}

# Inspect legacy records before changing their access. Do not follow junctions or
# change an entry with an unexpected owner or grant.
function Get-ConfidentialSetupTree([string]$Path) {
    Assert-SetupPath $Path
    try { $item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop }
    catch [System.Management.Automation.ItemNotFoundException] { return }
    $item
    if ($item.PSIsContainer) {
        foreach ($child in (Get-ChildItem -LiteralPath $Path -Force)) {
            Get-ConfidentialSetupTree $child.FullName
        }
    }
}

function Confirm-ConfidentialSetupDirectory([string]$Path, [switch]$Create, [switch]$Restore) {
    $policy = if ($Restore) { 'Repair' } else { 'Confidential' }
    $identity = Get-SetupOwnerSid
    $tree = @(Get-ConfidentialSetupTree $Path)
    if ($tree.Count -and -not $tree[0].PSIsContainer) { throw 'MINDy setup location is not a directory' }
    for ($i = 0; $i -lt $tree.Count; $i++) {
        $entry = $tree[$i]
        Assert-SetupAcl (Get-Acl -LiteralPath $entry.FullName) $identity.Value $entry.PSIsContainer $policy ($i -eq 0)
    }
    if ($Restore) {
        for ($i = 0; $i -lt $tree.Count; $i++) {
            $entry = $tree[$i]
            try {
                Assert-SetupPath $entry.FullName
                Assert-SetupAcl (Get-Acl -LiteralPath $entry.FullName) $identity.Value $entry.PSIsContainer 'Confidential' ($i -eq 0)
            } catch {
                Assert-SetupPath $entry.FullName
                Assert-SetupAcl (Get-Acl -LiteralPath $entry.FullName) $identity.Value $entry.PSIsContainer 'Repair'
                Set-ConfidentialSetupAccessList $entry.FullName $identity $entry.PSIsContainer
                Assert-PrivateSetupEntry $entry.FullName -Confidential
            }
        }
    }
    if ($Create) { New-PrivateSetupDirectory $Path -Confidential }
}

# A setup closed part-way through the repair below leaves some entries with the list the repair writes:
# setup-stops and its notes the account and SYSTEM, .mindy the account alone, each with full control, not
# inherited and protected from the parent. Accept exactly that list on the next run.
function Test-RepairedSetupStopAcl($Acl, [string]$Owner, [bool]$Directory, [bool]$KeepSystem) {
    if (-not $Acl.AreAccessRulesProtected) { return $false }
    $flags = if ($Directory) { 3 } else { 0 }
    $expected = if ($KeepSystem) { @($Owner, 'S-1-5-18') } else { @($Owner) }
    $seen = @()
    foreach ($entry in $Acl.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier])) {
        $sid = $entry.IdentityReference.Value
        if ($entry.AccessControlType -ne 'Allow' -or $entry.IsInherited -or [int]$entry.FileSystemRights -ne 0x1F01FF -or
            [int]$entry.InheritanceFlags -ne $flags -or $entry.PropagationFlags -ne 'None' -or
            $sid -notin $expected -or $sid -in $seen) { return $false }
        $seen += $sid
    }
    return $seen.Count -eq $expected.Count
}

# PC check 7: a setup that stopped before setup made its folders private left the profile's .mindy holding
# only setup-stops. Both folders were owned by Administrators, and every grant was inherited from the
# profile: the account, SYSTEM and Administrators with full control, and the PC's Codex sandbox group
# with read and run. Accept that, the list a repair closed part-way already wrote, and an entry the account
# owns, and nothing else. A deny rule is refused anywhere. Where the repair gives SYSTEM access (setup-stops
# and its notes), SYSTEM must already have it, so the repair never adds an account's access.
function Assert-LegacySetupStopAcl($Acl, [string]$Owner, [bool]$Directory, [bool]$KeepSystem) {
    $actualOwner = $Acl.GetOwner([Security.Principal.SecurityIdentifier]).Value
    if ($actualOwner -ne $Owner -and $actualOwner -ne 'S-1-5-32-544') { throw 'MINDy setup location is owned by another account' }
    foreach ($entry in $Acl.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier])) {
        if ($entry.AccessControlType -ne 'Allow') { throw 'MINDy setup location has a deny rule' }
    }
    if (Test-RepairedSetupStopAcl $Acl $Owner $Directory $KeepSystem) { return }
    $flags = if ($Directory) { 3 } else { 0 }
    $ownerFullAccess = $false
    $systemFullAccess = $false
    foreach ($entry in $Acl.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier])) {
        $sid = $entry.IdentityReference.Value
        $rights = [int]$entry.FileSystemRights
        $shape = [int]$entry.InheritanceFlags -eq $flags -and $entry.PropagationFlags -eq 'None'
        if ($sid -eq $Owner) {
            $ownerFullAccess = $ownerFullAccess -or ($shape -and $rights -eq 0x1F01FF)
        } elseif (-not ($shape -and $entry.IsInherited -and (
            ($rights -eq 0x1F01FF -and $sid -in 'S-1-5-18', 'S-1-5-32-544') -or
            ($rights -eq 0x001200A9 -and $sid -eq (Get-LocalCodexSandboxSid))))) {
            throw 'MINDy setup location grants access to another account'
        } elseif ($sid -eq 'S-1-5-18') {
            $systemFullAccess = $true
        }
    }
    if (-not $ownerFullAccess) { throw 'MINDy setup location does not grant the account access to its own files' }
    if ($KeepSystem -and -not $systemFullAccess) { throw 'MINDy setup location does not grant SYSTEM access to its own files' }
}

# Check the profile's .mindy, setup-stops and every note before changing anything. Then make the notes
# confidential and .mindy the account's alone, as setup would have made them. Notes keep their bytes.
# Any other owner, grant, deny rule, link or folder among the notes stops setup with nothing changed.
# Another entry beside setup-stops leaves the tree as it is for the private-folder check to refuse. Each
# write is whole, so a run closed between writes is finished by the next run.
function Repair-LegacySetupStopState([string]$HomeState) {
    $profile = Get-SetupProfilePath
    if (-not $profile -or $HomeState -ne (Join-Path $profile '.mindy')) { return }
    Assert-SetupPath $HomeState
    if (-not [IO.Directory]::Exists($HomeState)) { return }
    try { Assert-PrivateSetupEntry $HomeState; return } catch { } # Already private: nothing legacy to repair.
    $children = @(Get-ChildItem -LiteralPath $HomeState -Force)
    if ($children.Count -ne 1 -or $children[0].Name -cne 'setup-stops' -or -not $children[0].PSIsContainer) { return }
    $notes = @(Get-ConfidentialSetupTree $children[0].FullName)
    $identity = Get-SetupOwnerSid
    foreach ($entry in @(Get-Item -LiteralPath $HomeState -Force) + $notes) {
        Assert-SetupPath $entry.FullName
        if ($entry.LinkType -or ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw 'MINDy setup path contains a link' }
        if ($entry.PSIsContainer -and $entry.FullName -ne $HomeState -and $entry.FullName -ne $notes[0].FullName) {
            throw 'The earlier setup-stops folder contains a folder'
        }
        Assert-LegacySetupStopAcl (Get-Acl -LiteralPath $entry.FullName) $identity.Value $entry.PSIsContainer ($entry.FullName -ne $HomeState)
    }
    foreach ($entry in $notes) {
        Set-ConfidentialSetupAccessList $entry.FullName $identity $entry.PSIsContainer
        Assert-PrivateSetupEntry $entry.FullName -Confidential
    }
    Set-InstallSetupAccessList $HomeState $identity
    Assert-PrivateSetupEntry $HomeState
}

function Confirm-ConfidentialSetupStorage([string]$ClientRoot, [string]$HomeState, [switch]$Create, [switch]$Restore) {
    foreach ($path in (Get-ConfidentialSetupDirectories $ClientRoot $HomeState)) {
        Confirm-ConfidentialSetupDirectory $path -Create:$Create -Restore:$Restore
    }
}
