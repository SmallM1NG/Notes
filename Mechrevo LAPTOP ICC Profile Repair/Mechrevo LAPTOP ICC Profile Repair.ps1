#requires -Version 7.0
[CmdletBinding(SupportsShouldProcess)]
param(
    [switch]$Repair,
    [string]$Internal,
    [string]$External,
    [string]$Profile,
    [string]$BackupRoot = (Join-Path $PSScriptRoot 'Backups')
)
$ErrorActionPreference = 'Stop'
if (!$IsWindows) { throw 'Windows desktop required.' }
if (!$Repair -and ($Internal -or $External -or $Profile)) { throw 'Use -Repair with target parameters. Use -WhatIf to preview.' }
Add-Type -AssemblyName System.Windows.Forms
if (!('MonitorIcc' -as [type])) {
Add-Type @'
using System;
using System.Runtime.InteropServices;
using System.Text;
public static class MonitorIcc {
    [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)]
    struct Device {
        public int Size;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst=32)] public string Name;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst=128)] public string Description;
        public int Flags;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst=128)] public string Id;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst=128)] public string Key;
    }
    [DllImport("user32.dll", CharSet=CharSet.Unicode)]
    static extern bool EnumDisplayDevices(string name,int i,ref Device device,int flags);
    [DllImport("gdi32.dll", CharSet=CharSet.Unicode)]
    static extern IntPtr CreateDC(string driver,string device,string output,IntPtr init);
    [DllImport("gdi32.dll", CharSet=CharSet.Unicode)]
    static extern bool GetICMProfile(IntPtr dc,ref int len,StringBuilder path);
    [DllImport("gdi32.dll")] static extern bool DeleteDC(IntPtr dc);
    [DllImport("mscms.dll", CharSet=CharSet.Unicode, SetLastError=true)]
    public static extern bool InstallColorProfile(IntPtr machine,string file);
    public static string Identify(string name) {
        Device d=new Device(); d.Size=Marshal.SizeOf(d);
        string id=null;
        for(int i=0; EnumDisplayDevices(name,i,ref d,0); i++) {
            if((d.Flags & 1)==0) continue;
            if(id!=null) throw new Exception("Multiple active monitors on "+name+". Use Extend mode.");
            id=d.Id;
        }
        return id;
    }
    public static string Current(string name) {
        IntPtr dc=CreateDC("DISPLAY",name,null,IntPtr.Zero);
        if(dc==IntPtr.Zero) return null;
        try { int n=32768; var b=new StringBuilder(n);
              return GetICMProfile(dc,ref n,b)?b.ToString():null; }
        finally { DeleteDC(dc); }
    }
}
'@
}
$colorDir = Join-Path $env:windir 'System32\spool\drivers\color'
function Get-MonitorState {
    foreach ($screen in [Windows.Forms.Screen]::AllScreens) {
        $id = [MonitorIcc]::Identify($screen.DeviceName)
        if ($id -notmatch '^MONITOR\\([A-Z0-9_-]+)\\(\{4d36e96e-e325-11ce-bfc1-08002be10318\}\\\d{4})$') {
            throw "Unsupported monitor ID '$id'. Use a local extended desktop."
        }
        $model = $Matches[1]
        $driver = $Matches[2]
        $machine = "HKLM:\SYSTEM\CurrentControlSet\Control\Class\$driver"
        $user = "HKCU:\Software\Microsoft\Windows NT\CurrentVersion\ICM\ProfileAssociations\Display\$driver"
        $m = Get-ItemProperty -LiteralPath $machine
        $u = if (Test-Path -LiteralPath $user) { Get-ItemProperty -LiteralPath $user }
        [pscustomobject]@{
            Target = "$model/" + ($driver.Split('\')[-1])
            Display = $screen.DeviceName
            Primary = $screen.Primary
            Effective = [MonitorIcc]::Current($screen.DeviceName)
            SystemICC = $m.ICMProfile
            UserICC = $u.ICMProfile
            Snapshot = $u.ICMProfileSnapshot
            PerUser = [bool]$u.UsePerUserProfiles
            MachineKey = $machine
            UserKey = $user
        }
    }
}
function Show-Monitors($items) {
    $items | Format-List Target,Display,Primary,Effective,SystemICC,UserICC,Snapshot,PerUser | Out-Host
}
function Test-DisplayProfile([string]$path) {
    $file = Get-Item -LiteralPath $path
    if ($file.Extension -notin '.icc','.icm' -or $file.Length -lt 132) { return $false }
    $stream = $file.OpenRead()
    try {
        $b = [byte[]]::new(132)
        if ($stream.Read($b,0,132) -ne 132) { return $false }
        $ascii = [Text.Encoding]::ASCII
        [Array]::Reverse($b,0,4)
        [Array]::Reverse($b,128,4)
        $size = [BitConverter]::ToUInt32($b,0)
        $tags = [BitConverter]::ToUInt32($b,128)
        return ($size -eq $file.Length -and $tags -gt 0 -and (132+12L*$tags) -le $size -and
            $ascii.GetString($b,36,4) -ceq 'acsp' -and $ascii.GetString($b,12,8) -ceq 'mntrRGB ')
    } finally { $stream.Dispose() }
}
$before = @(Get-MonitorState)
Show-Monitors $before
if (!$Repair) {
    Write-Host 'OEM candidates (header check only; verify panel and serial before use):'
    foreach ($root in @($env:ProgramFiles,${env:ProgramFiles(x86)} ) | Where-Object { $_ } | Sort-Object -Unique) {
        Get-ChildItem -Path "$root\OEM\*\UniwillService\MyControlCenter\ICCProfile\*" -File -ErrorAction SilentlyContinue |
            Where-Object Extension -in '.icm','.icc' | ForEach-Object {
                if (Test-DisplayProfile $_.FullName) { Write-Host $_.FullName }
                else { Write-Warning "Invalid header or empty: $($_.Name)" }
            }
    }
    return
}
function Select-Target($items,[string]$target) {
    $found = @($items | Where-Object Target -eq $target)
    if ($found.Count -ne 1) { throw "Specify a unique active Target from the report: '$target'." }
    return $found[0]
}
if (!$Internal -or !$External -or !$Profile -or $Internal -eq $External) {
    throw 'Specify different -Internal and -External targets and a trusted -Profile path.'
}
$panel = Select-Target $before $Internal
$other = Select-Target $before $External
if ($panel.MachineKey -eq $other.MachineKey) { throw 'Shared driver key. Aborting.' }
$source = Get-Item -LiteralPath $Profile
if (!(Test-DisplayProfile $source.FullName)) { throw 'Invalid RGB display profile header.' }
$name = $source.Name
if ($name -notmatch '^[A-Za-z0-9_-]+[.](icm|icc)$' -or $name -match '^(sRGB|wsRGB)') {
    throw 'Use the original OEM filename (letters, numbers, underscores and hyphens).'
}
if ($name -match '^([A-Za-z0-9]{7})_' -and $Matches[1] -ne $Internal.Split('/')[0]) {
    throw 'OEM filename prefix does not match the selected internal panel.'
}
$dest = Join-Path $colorDir $name
$hash = (Get-FileHash -LiteralPath $source.FullName).Hash
$install = !(Test-Path -LiteralPath $dest)
if (!$install -and (Get-FileHash -LiteralPath $dest).Hash -ne $hash) { throw 'Different installed file with same name. No overwrite.' }
$changes = [Collections.Generic.List[object]]::new()
function Add-Change($key,$value,$operation) {
    if (!(Test-Path -LiteralPath $key)) { return }
    $entry = Get-Item -LiteralPath $key
    $old = $entry.GetValue($value)
    if ($null -ne $old) {
        if ($entry.GetValueKind($value) -ne 'MultiString') { throw "Unexpected type: $key\$value" }
        if (@($old | Where-Object { $_ -and $_ -ne $name }).Count) { throw "Other profile present: $key\$value. Review manually." }
    }
    if (($operation -eq 'Remove' -and $old -contains $name) -or
        ($operation -eq 'Set' -and $old -notcontains $name)) {
        $changes.Add([pscustomobject]@{Key=$key;Value=$value;Action=$operation;Previous=$old})
    }
}
Add-Change $panel.MachineKey ICMProfile Set
if ($panel.PerUser) { Add-Change $panel.UserKey ICMProfile Set }
Add-Change $other.MachineKey ICMProfile Remove
Add-Change $other.UserKey ICMProfile Remove
Add-Change $other.UserKey ICMProfileSnapshot Remove
Write-Host "Source: $($source.FullName)  SHA256: $hash"
Write-Host "Install missing file: $install"
$changes | Format-List Key,Value,Action,Previous | Out-Host
if ($install -or $changes.Count) {
    if (!$PSCmdlet.ShouldProcess("$Internal <- $name; remove only $name from $External",'Back up and repair display associations')) { return }
    $principal = [Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())
    if (!$principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw 'Run pwsh as administrator under the same account.' }
    $backup = Join-Path $BackupRoot (Get-Date -Format 'yyyyMMdd-HHmmss-fff')
    New-Item -Path $backup -ItemType Directory | Out-Null
    Write-Host "Backup: $backup"
    @{Before=$before;Changes=$changes;FileWasMissing=$install;SHA256=$hash} | ConvertTo-Json -Depth 6 |
        Set-Content -LiteralPath (Join-Path $backup 'before.json')
    foreach ($key in $panel.MachineKey,$panel.UserKey,$other.MachineKey,$other.UserKey) {
        if (Test-Path -LiteralPath $key) {
            $out = Join-Path $backup ($key.Substring(0,4)+'-'+($key.Split('\')[-1])+'.reg')
            & "$env:windir\System32\reg.exe" export ($key.Replace(':','')) $out
            if ($LASTEXITCODE) { throw "Backup failed: $key" }
        }
    }
    $copy = Join-Path $backup $name
    Copy-Item -LiteralPath $source.FullName -Destination $copy
    if ((Get-FileHash -LiteralPath $copy).Hash -ne $hash) { throw 'Backup hash mismatch.' }
    if (($before | ConvertTo-Json -Depth 5) -ne (Get-MonitorState | ConvertTo-Json -Depth 5)) { throw 'Display settings changed. Recheck.' }
    if ($install) {
        if (![MonitorIcc]::InstallColorProfile([IntPtr]::Zero,$copy)) { throw "InstallColorProfile failed: $([Runtime.InteropServices.Marshal]::GetLastWin32Error())" }
    }
    if ((Get-FileHash -LiteralPath $dest).Hash -ne $hash) { throw 'Installed profile hash mismatch.' }
    foreach ($change in $changes) {
        if ($change.Action -eq 'Remove') {
            Remove-ItemProperty -LiteralPath $change.Key -Name $change.Value
        } else {
            New-ItemProperty -LiteralPath $change.Key -Name $change.Value -PropertyType MultiString -Value ([string[]]@($name)) -Force | Out-Null
        }
    }
} else { Write-Host 'No changes needed. Verifying current profiles.' }
$after = @(Get-MonitorState)
Show-Monitors $after
$p = Select-Target $after $Internal
$e = Select-Target $after $External
if ($p.SystemICC -notcontains $name -or ($p.PerUser -and $p.UserICC -notcontains $name) -or
    $p.Effective -ne $dest -or (Get-FileHash -LiteralPath $dest).Hash -ne $hash -or
    $e.SystemICC -contains $name -or $e.UserICC -contains $name -or $e.Snapshot -contains $name -or
    !$e.Effective -or !(Test-Path -LiteralPath $e.Effective -PathType Leaf) -or [IO.Path]::GetFileName($e.Effective) -eq $name) {
    throw 'Verification failed. Check the report before retrying. Changes may already be applied.'
}
Write-Host "Verified: $Internal uses $name. $External uses $($e.Effective)." -ForegroundColor Green
