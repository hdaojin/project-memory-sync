# PowerShell 7. Run with pwsh -NoProfile -File. Hook events arrive only on stdin.
param([string]$Token, [string]$Status)

$ErrorActionPreference = 'Stop'
$utf8 = [Text.UTF8Encoding]::new($false, $true)
[Console]::OutputEncoding = $utf8
$magic = 'project-memory-sync:v1:'
$validStates = @('pending', 'synced', 'unchanged', 'skipped', 'failed')
$expiry = [DateTime]::UtcNow.AddDays(-7)

function Get-TemporaryBase {
    if ($IsWindows) { return [Environment]::GetEnvironmentVariable('TEMP', 'User') }
    return [IO.Path]::GetTempPath()
}

function Assert-PlainPath([string]$Path) {
    $attributes = [IO.File]::GetAttributes($Path)
    if ($attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Unsafe path' }
}

function New-Record([string]$Path, [string]$Value) {
    # CreateNew is the single winner election for concurrent Stop invocations.
    $stream = [IO.File]::Open($Path, 'CreateNew', 'Write', 'None')
    try {
        $bytes = $utf8.GetBytes($magic + $Value)
        $stream.Write($bytes, 0, $bytes.Length)
    } finally { $stream.Dispose() }
}

function Read-Record([string]$Path) {
    Assert-PlainPath $Path
    if ([IO.FileInfo]::new($Path).Length -gt 64) { throw 'Invalid record' }
    $value = $utf8.GetString([IO.File]::ReadAllBytes($Path))
    if (!$value.StartsWith($magic, [StringComparison]::Ordinal)) { throw 'Invalid marker' }
    return $value.Substring($magic.Length)
}

function Get-StateRoot([bool]$Create) {
    $base = Get-TemporaryBase
    if (!$base -or ![IO.Path]::IsPathFullyQualified($base)) { throw 'Missing TEMP' }
    $parent = [IO.DirectoryInfo]::new($base)
    for ($dir = $parent; $null -ne $dir; $dir = $dir.Parent) { Assert-PlainPath $dir.FullName }
    $root = [IO.Path]::Combine($parent.FullName, 'project-memory-sync-v1')
    $marker = [IO.Path]::Combine($root, '.owner')
    if ($Create -and ![IO.Directory]::Exists($root)) {
        $null = [IO.Directory]::CreateDirectory($root)
        Assert-PlainPath $root
        New-Record $marker 'owner'
    }
    Assert-PlainPath $root
    if ((Read-Record $marker) -cne 'owner') { throw 'Unowned directory' }
    return $root
}

function Remove-ExpiredRecords([string]$Root) {
    # Only direct children bearing both our exact filename and content markers.
    try {
        foreach ($path in [IO.Directory]::EnumerateFiles($Root)) {
            if ([IO.Path]::GetFileName($path) -cnotmatch '\A[0-9a-f]{64}\.(state|reminded)\z') { continue }
            if ([IO.Path]::GetDirectoryName($path) -cne $Root) { continue }
            try {
                Assert-PlainPath $Root
                Assert-PlainPath $path
                if ([IO.File]::GetLastWriteTimeUtc($path) -ge $expiry) { continue }
                $value = Read-Record $path
                if ($path.EndsWith('.state') -and $validStates -cnotcontains $value) { continue }
                if ($path.EndsWith('.reminded') -and $value -cne 'reminded') { continue }
                [IO.File]::Delete($path)
            } catch { continue }
        }
    } catch { return }
}

function Set-TurnStatus {
    if ($Token -cnotmatch '\A[0-9a-f]{64}\z' -or $validStates -cnotcontains $Status) { throw 'Invalid arguments' }
    $root = Get-StateRoot $true
    if ($Status -ceq 'pending') { Remove-ExpiredRecords $root }
    $path = [IO.Path]::Combine($root, "$Token.state")
    if ([IO.File]::Exists($path)) {
        if ($validStates -cnotcontains (Read-Record $path)) { throw 'Foreign record' }
        # Replace the directory entry, never truncate a possible hard link.
        $temp = [IO.Path]::Combine($root, ([Guid]::NewGuid().ToString('N') + '.tmp'))
        New-Record $temp $Status
        try { [IO.File]::Move($temp, $path, $true) }
        finally { [IO.File]::Delete($temp) }
    } else { New-Record $path $Status }
    if ((Read-Record $path) -cne $Status) { throw 'Readback failed' }
}

function Invoke-MemoryHook {
    [Console]::InputEncoding = $utf8
    $options = @{}
    if ($PSVersionTable.PSVersion -ge [version]'7.5') { $options.DateKind = 'String' }
    $event = [Console]::In.ReadToEnd() | ConvertFrom-Json -AsHashtable -NoEnumerate @options
    if ($event -isnot [Collections.IDictionary]) { return @{} }
    foreach ($key in @('session_id', 'turn_id', 'hook_event_name')) {
        $id = $event[$key]
        if ($id -isnot [string] -or [string]::IsNullOrWhiteSpace($id) -or $id.Contains([char]0)) { return @{} }
    }
    $inputBytes = $utf8.GetBytes($event.session_id + [char]0 + $event.turn_id)
    $hash = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($inputBytes)).ToLowerInvariant()
    if ($event.hook_event_name -ceq 'UserPromptSubmit') {
        return @{ hookSpecificOutput = @{
            hookEventName = 'UserPromptSubmit'
            additionalContext = "The main agent should use the project memory skill when relevant. Only for relevant tasks, register the turn and check project documentation sync before finishing. Stay within the original authorization. / 主智能体请按相关性使用 `$project-memory-sync，仅相关任务登记并在结束前检查项目文档同步，遵守原授权范围。PMS_TURN=$hash"
        } }
    }
    if ($event.hook_event_name -cne 'Stop') { return @{} }
    if ($event.Contains('stop_hook_active') -and ($event.stop_hook_active -isnot [bool] -or $event.stop_hook_active)) { return @{} }
    $root = Get-StateRoot $false
    $path = [IO.Path]::Combine($root, "$hash.state")
    if ((Read-Record $path) -cne 'pending' -or [IO.File]::GetLastWriteTimeUtc($path) -lt $expiry) { return @{} }
    New-Record ([IO.Path]::Combine($root, "$hash.reminded")) 'reminded'
    return @{ decision = 'block'; reason = 'Complete the project documentation sync check for this turn within the original authorization. For read-only tasks or when writes are unauthorized, report recommendations only and leave the project unchanged. / 请补做本轮项目文档同步检查，遵守原授权范围。只读或未获授权时仅报告建议，不写入项目。' }
}

$registration = $PSBoundParameters.Count -gt 0 -or $args.Count -gt 0
try {
    if ($registration) {
        if ($args.Count) { throw 'Unexpected arguments' }
        Set-TurnStatus
        $result = @{}
    } else { $result = Invoke-MemoryHook }
    [Console]::WriteLine((ConvertTo-Json -InputObject $result -Depth 4 -Compress))
} catch {
    [Console]::WriteLine('{}')
    if ($registration) {
        [Console]::Error.WriteLine('Could not record the project documentation sync status. Complete the check manually for this turn. No privilege elevation or directory change is needed. / 项目文档同步状态登记失败，请手动完成本轮检查。无需提权或更改目录。')
        exit 1
    }
}
exit 0
