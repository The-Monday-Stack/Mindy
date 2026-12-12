$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
try {
    Add-Type -TypeDefinition @'
using System;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Threading;

public static class MindyCredentialManager {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    private struct Credential {
        public uint Flags, Type;
        public string TargetName, Comment;
        public System.Runtime.InteropServices.ComTypes.FILETIME LastWritten;
        public uint CredentialBlobSize;
        public IntPtr CredentialBlob;
        public uint Persist, AttributeCount;
        public IntPtr Attributes;
        public string TargetAlias, UserName;
    }

    [DllImport("Advapi32.dll", ExactSpelling = true, CharSet = CharSet.Unicode, SetLastError = true)]
    private static extern bool CredReadW(string target, uint type, uint flags, out IntPtr credential);
    [DllImport("Advapi32.dll", ExactSpelling = true, CharSet = CharSet.Unicode, SetLastError = true)]
    private static extern bool CredWriteW(ref Credential credential, uint flags);
    [DllImport("Advapi32.dll", ExactSpelling = true)]
    private static extern void CredFree(IntPtr credential);

    public static byte[] Read(string target) {
        IntPtr pointer;
        if (!CredReadW(target, 1, 0, out pointer)) {
            int error = Marshal.GetLastWin32Error();
            if (error == 1168) return null;
            throw new Win32Exception(error);
        }
        try {
            var value = (Credential)Marshal.PtrToStructure(pointer, typeof(Credential));
            if (value.CredentialBlobSize == 0 || value.CredentialBlobSize > 2560 || value.CredentialBlob == IntPtr.Zero)
                throw new InvalidOperationException();
            var bytes = new byte[value.CredentialBlobSize];
            Marshal.Copy(value.CredentialBlob, bytes, 0, bytes.Length);
            return bytes;
        } finally { CredFree(pointer); }
    }

    public static FileStream LockWrites() {
        // Each Windows account has its own local application data. Keep this empty file
        // so writes also serialize between two sessions of the same Windows account.
        var home = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
        if (String.IsNullOrEmpty(home)) throw new InvalidOperationException();
        var folder = Path.Combine(home, "MINDY");
        Directory.CreateDirectory(folder);
        var path = Path.Combine(folder, "credential-write.lock");
        var wait = Stopwatch.StartNew();
        while (true) {
            try { return new FileStream(path, FileMode.OpenOrCreate, FileAccess.ReadWrite, FileShare.None); }
            catch (IOException error) {
                const int sharingViolation = unchecked((int)0x80070020);
                if (error.HResult != sharingViolation || wait.ElapsedMilliseconds >= 10000) throw;
                Thread.Sleep(50);
            }
        }
    }

    public static void Write(string target, byte[] bytes, string label) {
        var pinned = GCHandle.Alloc(bytes, GCHandleType.Pinned);
        try {
            var value = new Credential {
                Type = 1, // CRED_TYPE_GENERIC
                TargetName = target,
                Comment = label,
                CredentialBlobSize = (uint)bytes.Length,
                CredentialBlob = pinned.AddrOfPinnedObject(),
                Persist = 2, // CRED_PERSIST_LOCAL_MACHINE, scoped to the current Windows user
                UserName = String.IsNullOrEmpty(label) ? "MINDY" : label
            };
            if (!CredWriteW(ref value, 0)) throw new Win32Exception(Marshal.GetLastWin32Error());
        } finally { pinned.Free(); }
    }
}
'@

    # One operation byte and 64 ASCII hex characters for the target.
    # Writes append a 2-byte label length, a UTF-16LE label, then secret bytes.
    # The private pipe is the only input which can carry a secret.
    $inputStream = [Console]::OpenStandardInput()
    $request = [byte[]]::new(3140)
    $length = 0
    while ($length -lt $request.Length) {
        $count = $inputStream.Read($request, $length, $request.Length - $length)
        if ($count -eq 0) { break }
        $length += $count
    }
    if ($length -lt 65 -or $length -ge $request.Length) { exit 2 }
    $operation = $request[0]
    $id = [Text.Encoding]::ASCII.GetString($request, 1, 64)
    if ($id -cnotmatch '^[0-9a-f]{64}$') { exit 2 }
    $target = 'MINDY:' + $id
    if ($operation -eq 1 -and $length -eq 65) {
        $previous = [MindyCredentialManager]::Read($target)
        if ($null -eq $previous) { exit 3 }
        [Console]::OpenStandardOutput().Write($previous, 0, $previous.Length)
        exit 0
    }
    if ($operation -notin 2, 3, 4 -or $length -lt 68) { exit 2 }
    $labelLength = [BitConverter]::ToUInt16($request, 65)
    $secretOffset = 67 + $labelLength
    $secretLength = $length - $secretOffset
    if ($labelLength -gt 512 -or ($labelLength % 2) -ne 0 -or $secretLength -lt 1 -or $secretLength -gt 2560) { exit 2 }
    $label = [Text.Encoding]::Unicode.GetString($request, 67, $labelLength)
    $secret = [byte[]]::new($secretLength)
    [Array]::Copy($request, $secretOffset, $secret, 0, $secret.Length)

    # CredWriteW can replace an existing credential. Keep the comparison and write together.
    $writeLock = [MindyCredentialManager]::LockWrites()
    if ($operation -ne 4) {
        $previous = [MindyCredentialManager]::Read($target)
        if ($null -ne $previous) {
            if ($operation -eq 2 -and [Collections.StructuralComparisons]::StructuralEqualityComparer.Equals($previous, $secret)) { exit 0 }
            exit 4
        }
    }
    [MindyCredentialManager]::Write($target, $secret, $label)
    exit 0
} catch {
    exit 2
} finally {
    foreach ($bytes in @($request, $secret, $previous)) {
        if ($null -ne $bytes) { [Array]::Clear($bytes, 0, $bytes.Length) }
    }
    if ($null -ne $writeLock) { $writeLock.Dispose() }
}
