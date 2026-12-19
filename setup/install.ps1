#requires -Version 7.0
[CmdletBinding()]
param(
    [switch]$Rehearse,
    [string]$ExpectedAgentsHash
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if (!$IsWindows) { throw 'This script is for Windows. On other platforms, you can copy the portable skill separately. / 本脚本面向 Windows。其他平台可单独复制通用技能。' }
$utf8 = [Text.UTF8Encoding]::new($false,$true)
$pack = Split-Path -Parent $PSScriptRoot
$source = Join-Path $pack 'project-memory-sync'
$tag = (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [guid]::NewGuid().ToString('N').Substring(0,8)
$base = $HOME
$codex = if ($env:CODEX_HOME) { [IO.Path]::GetFullPath($env:CODEX_HOME) } else { Join-Path $HOME '.codex' }
$backupBase = Join-Path (Split-Path -Parent $pack) 'backup'
if ($Rehearse) {
    $base = Join-Path (Split-Path -Parent $pack) "qa/trial-$tag"
    $codex = Join-Path $base '.codex'
    [void][IO.Directory]::CreateDirectory($codex)
    [IO.File]::WriteAllText((Join-Path $codex 'AGENTS.md'), "# Existing instructions`r`n", $utf8)
    [IO.File]::WriteAllText((Join-Path $codex 'hooks.json'), '{"hooks":{"SessionStart":[{"hooks":[{"type":"command","command":"echo smoke"}]}]}}', $utf8)
    $backupBase = Join-Path $base 'backup'
}
$backup = Join-Path $backupBase "project-memory-sync-$tag"
$dest = Join-Path $base '.agents/skills/project-memory-sync'
$agents = Join-Path $codex 'AGENTS.md'
$hooks = Join-Path $codex 'hooks.json'
function Assert-PlainLocation([string]$Location) {
    if ($Location.StartsWith('\\')) { throw 'The installation path must be local. / 安装路径必须位于本机。' }
    for ($p = [IO.Path]::GetFullPath($Location); $p; $p = [IO.Path]::GetDirectoryName($p)) {
        if ((Test-Path -LiteralPath $p) -and ((Get-Item -Force -LiteralPath $p).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw "Check this link or reparse point first / 请先核实链接或重解析点 $p"
        }
    }
}
function Get-Digest([string]$FileName) { (Get-FileHash -LiteralPath $FileName -Algorithm SHA256).Hash }
function Read-Utf8File([string]$FileName) {
    $content = $utf8.GetString([IO.File]::ReadAllBytes($FileName))
    if ($content.Contains([char]0)) { throw "Only UTF-8 files are supported / 仅支持 UTF-8 文件 $FileName" }
    return $content
}
function Write-Checked([string]$Target, [string]$Text, [string]$OriginalHash) {
    $tmp = Join-Path ([IO.Path]::GetDirectoryName($Target)) ('.pms-' + $tag + '.tmp')
    $bytes = $utf8.GetBytes($Text)
    $stream = [IO.File]::Open($tmp, 'CreateNew', 'Write', 'None')
    try { $stream.Write($bytes,0,$bytes.Length) } finally { $stream.Dispose() }
    if ((Read-Utf8File $tmp) -cne $Text) { throw "The staged file differs from the intended content / 暂存写入不一致 $tmp" }
    if ($OriginalHash) {
        if ((Get-Digest $Target) -cne $OriginalHash) { throw "A concurrent change was detected. Writing stopped / 并发修改，已停止写入 $Target" }
        [IO.File]::Replace($tmp,$Target,[System.Management.Automation.Language.NullString]::Value)
    } else { [IO.File]::Move($tmp,$Target) }
    if ((Read-Utf8File $Target) -cne $Text) { throw "The content read back differs from the intended content / 回读不一致 $Target" }
}
foreach ($p in @($dest,$agents,$hooks,$backup,$source)) { Assert-PlainLocation $p }
if ((Test-Path -LiteralPath $dest) -or (Test-Path -LiteralPath (Join-Path $codex 'skills/project-memory-sync'))) { throw 'A skill with this name already exists. Nothing was overwritten. / 同名技能已存在，未覆盖。' }
if (Test-Path -LiteralPath (Join-Path $codex 'AGENTS.override.md')) { throw 'Check the precedence of AGENTS.override.md first. / 请先核对 AGENTS.override.md 的优先级。' }
if (Test-Path -LiteralPath $backup) { throw 'The backup location is already in use. / 备份位置已使用。' }
$manifest = Join-Path $pack 'SHA256SUMS.txt'
$files = @(Get-ChildItem -LiteralPath $source -Force -Recurse -File)
if ($files.Count -ne 16) { throw 'The skill file list is incomplete or contains unexpected files. / 技能文件清单不完整或含意外文件。' }
if ((Get-ChildItem -LiteralPath $source -Recurse -Force | Where-Object { $_.Attributes -band [IO.FileAttributes]::ReparsePoint })) { throw 'The installation source contains a link. / 安装源中存在链接。' }
$checked = @{}
foreach ($line in [IO.File]::ReadAllLines($manifest,$utf8)) {
    if ($line -notmatch '^([a-fA-F0-9]{64})  ([a-zA-Z0-9_./-]+)$') { throw 'The checksum manifest has an invalid format. / 校验清单格式错误。' }
    $name = $Matches[2]; $digest = $Matches[1]
    if ($name.StartsWith('/') -or $name.Contains('..') -or $checked.ContainsKey($name)) {throw 'The manifest contains an invalid path. / 清单路径错误。'}
    if ((Get-Digest (Join-Path $pack $name)) -ne $digest) { throw "File checksum verification failed / 文件校验失败 $name" }
    $checked[$name] = $digest
}
foreach ($file in $files) {
    if (!$checked.ContainsKey([IO.Path]::GetRelativePath($pack,$file.FullName).Replace('\','/'))) { throw 'A skill file is missing from the manifest. / 技能文件不在清单中。' }
}
foreach ($name in 'setup/hooks.example.json','setup/AGENTS.fragment.md','setup/install.ps1') {
    if (!$checked.ContainsKey($name)) { throw 'A configuration source file is missing from the manifest. / 配置源不在清单中。' }
}
$hashes = @{}
foreach ($target in @($agents,$hooks)) {
    $hashes[$target] = if (Test-Path -LiteralPath $target -PathType Leaf) { Get-Digest $target } else { '' }
}
if ($ExpectedAgentsHash -and $hashes[$agents] -ne $ExpectedAgentsHash) { throw 'The global rules have changed. Review them again. / 全局规则已变化，请重新核对。' }
$aText = if ($hashes[$agents]) { Read-Utf8File $agents } else { '' }
if ($aText -match 'project-memory-sync|## 项目记忆管理') { throw 'Project memory rules already exist. No duplicate rules were added. / 已存在记忆规则，未重复追加。' }
$nl = if ($aText.Contains("`r`n")) { "`r`n" } else { "`n" }
$fragment = ((Read-Utf8File (Join-Path $PSScriptRoot 'AGENTS.fragment.md')).Trim() -replace '\r?\n',$nl)
$separator = if (!$aText) { '' } elseif ($aText.EndsWith($nl)) { $nl } else { $nl+$nl }
$newAgents = $aText + $separator + $fragment + $nl
$hText = if ($hashes[$hooks]) { Read-Utf8File $hooks } else { '{"hooks":{}}' }
if ($hText -match 'project-memory-sync|memory-hook\.ps1') { throw 'Hooks with this name already exist. Review them first. / 已存在同名 Hooks，请先检查。' }
$options = @{}
if ($PSVersionTable.PSVersion -ge [version]'7.5') { $options.DateKind = 'String' }
$config = $hText.TrimStart([char]0xFEFF) | ConvertFrom-Json -AsHashtable -NoEnumerate @options
if ($config -isnot [Collections.IDictionary]) { throw 'The structure of hooks.json is invalid. / hooks.json 结构无效。' }
if (!$config.Contains('hooks')) { $config['hooks'] = @{} }
if ($config.hooks -isnot [Collections.IDictionary]) { throw 'The hooks field is invalid. / hooks 字段无效。' }
$example = Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot 'hooks.example.json') | ConvertFrom-Json -AsHashtable
$scriptPath = Join-Path $dest 'scripts/memory-hook.ps1'
if ($scriptPath -match '["`$%!\r\n]') {throw 'The path contains characters that require special handling. / 路径中含需单独处理的字符。'}
$command = 'pwsh.exe -NoLogo -NoProfile -NonInteractive -File "' + $scriptPath + '"'
foreach ($event in @('UserPromptSubmit','Stop')) {
    if (!$config.hooks.Contains($event)) { $config.hooks[$event] = @() }
    if ($config.hooks[$event] -isnot [Array]) { throw "The existing hook event entry must be an array. / 现有 $event 必须为数组。" }
    $group = $example.hooks[$event][0]
    $group.hooks[0].command = $command
    $config.hooks[$event] += @($group)
}
$newHooks = (ConvertTo-Json -InputObject $config -Depth 100 -WarningAction Stop) + "`n"
$null = ConvertFrom-Json -InputObject $newHooks -AsHashtable
[void][IO.Directory]::CreateDirectory($backup)
Write-Output "Backup directory / 备份目录 $backup"
$record = [ordered]@{}
foreach ($target in @($agents,$hooks)) {
    $leaf = [IO.Path]::GetFileName($target)
    if ($hashes[$target]) {
        $copy = Join-Path $backup $leaf
        [IO.File]::Copy($target,$copy,$false)
        if ((Get-Digest $copy) -cne $hashes[$target]) { throw 'Verification of the original configuration backup failed. / 原配置备份校验失败。' }
    } elseif (Test-Path -LiteralPath $target) { throw 'A new configuration file was detected. Review the configuration again. / 检测到新增配置，请重新检查。' }
    $record[$leaf] = @{existed=[bool]$hashes[$target];before=$hashes[$target]}
}
[IO.File]::WriteAllText((Join-Path $backup 'before.json'),($record | ConvertTo-Json -Depth 5),$utf8)
[void][IO.Directory]::CreateDirectory($codex)
$parent = Split-Path -Parent $dest
[void][IO.Directory]::CreateDirectory($parent)
$stage = Join-Path $parent ('.pms-stage-' + $tag)
if (Test-Path -LiteralPath $stage) {throw 'The staging path is already in use. / 暂存路径冲突。'}
[void][IO.Directory]::CreateDirectory($stage)
foreach ($file in $files) {
    $name = [IO.Path]::GetRelativePath($source,$file.FullName)
    $out = Join-Path $stage $name
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $out))
    [IO.File]::Copy($file.FullName,$out,$false)
    if ((Get-Digest $out) -ne $checked['project-memory-sync/'+$name.Replace('\','/')]) {throw "The staged content differs from the expected content / 暂存内容不一致 $name"}
}
[IO.Directory]::Move($stage,$dest)
Write-Checked $agents $newAgents $hashes[$agents]
Write-Checked $hooks $newHooks $hashes[$hooks]
foreach ($file in $files) {
    $name = [IO.Path]::GetRelativePath($source,$file.FullName)
    if ((Get-Digest (Join-Path $dest $name)) -ne $checked['project-memory-sync/'+$name.Replace('\','/')]) {throw "The installed content differs from the expected content / 安装内容不一致 $name"}
}
foreach ($target in @($agents,$hooks)) { $record[[IO.Path]::GetFileName($target)]['after'] = Get-Digest $target }
[IO.File]::WriteAllText((Join-Path $backup 'verified.json'),($record|ConvertTo-Json -Depth 5),$utf8)
[pscustomobject]@{skill=$dest;verifiedFiles=$files.Count;agents=$agents;hooks=$hooks;backup=$backup;rehearsal=[bool]$Rehearse} | ConvertTo-Json
