#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Path,
    [ValidateRange(0,12)][int]$MaxDepth = 4
)
$ErrorActionPreference = 'Stop'
$WarningPreference = 'SilentlyContinue'
$ProgressPreference = 'SilentlyContinue'
$limit = 25000
$maxBytes = 2MB
$maxDocs = 300
$maxLinks = 3000
$docs = [Collections.Generic.List[object]]::new()
$repos = [Collections.Generic.List[object]]::new()
$links = [Collections.Generic.List[object]]::new()
$risks = [Collections.Generic.HashSet[string]]::new()
$skips = [ordered]@{ excluded=0; reparse=0; depth=0; unreadable=0; oversized=0; unsupportedEncoding=0 }
$seen = 0
$utf8 = [Text.UTF8Encoding]::new($false,$true)
$exclude = '^(?:\.git|\.hg|\.svn|\.ssh|\.gnupg|\.aws|\.azure|\.kube|\.docker|\.config|\.codex|\.env.*|\.venv.*|venv|env|node_modules|vendor|dist|build|target|out|coverage|__pycache__|\.tox|\.cache|\.uv-cache|\.pytest_cache|\.mypy_cache|\.ruff_cache|\.next|\.idea|\.vs|\.vscode|secrets?|credentials?|private|keys?|certs?|passwords?|tokens?|AppData|System Volume Information|\$Recycle\.Bin)$'
$sensitive = '(?i)(?:^|[. _-])(?:secrets?|credentials?|passwords?|passwd|tokens?|private[-_]?key|api[-_]?key|auth|id_rsa|id_ed25519)(?:[. _-]|$)|\.(?:pem|pfx|p12|key|kdbx)$|(?:gh[pousr]_|github_pat_|sk-|AKIA|ASIA)[a-zA-Z0-9_-]{10,}|[a-zA-Z0-9_-]{36,}|[\x00-\x1f]'
function Test-BlockedName([string]$Name) {
    $Name -match $exclude -or $Name -match $sensitive
}
function Test-Reparse([IO.FileSystemInfo]$Item) {
    ($Item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0
}
function Test-Candidate([string]$Relative) {
    $Relative -match '(?:^|/)(?:agents|lessons-learned|context|readme|memory|project[-_ ]?memory|project[-_ ]?context|claude|gemini|glossary|architecture|roadmap|changelog|decisions?|status|todo|progress|handoff|contributing|overview|项目记忆|项目上下文|项目概览|开发进度|变更记录)(?:[._-][^/]*)?\.md$' -or
    $Relative -match '(?:^|/)(?:memory|project-memory|adr|decisions|context|lessons-learned|archive/handoff)/.+\.md$'
}
function Get-LinkState([string]$Target,[string]$Relative) {
    if (!$Target -or $Target.StartsWith('#')) { return 'skipped:fragment' }
    if ($Target -match '^[a-z][a-z0-9+.-]*://' -and $Target -notmatch '^file:') { return 'skipped:remote' }
    if ($Target -match '^(?:mailto|tel|data|javascript):') { return 'skipped:scheme' }
    $raw = ($Target -split '[?#]',2)[0]
    if (!$raw) { return 'skipped:query' }
    if ($raw -match '%(?![0-9A-Fa-f]{2})') { return 'invalid:encoding' }
    $value = [Uri]::UnescapeDataString($raw).Replace('\','/')
    if ($value -match '^/|^[a-z]:|^file:') { return 'outside:absolute' }
    if ($value -match '[:*?"<>|\x00-\x1f]|\$\{|\{\{') { return 'skipped:unsupported' }
    $parts = [Collections.Generic.List[string]]::new()
    foreach ($part in (($Relative -replace '[^/]+$','') + $value).Split('/')) {
        if (!$part -or $part -eq '.') { continue }
        if ($part -eq '..') {
            if (!$parts.Count) { return 'outside:parent' }
            $parts.RemoveAt($parts.Count - 1)
            continue
        }
        if ((Test-BlockedName $part) -or $part -match '[. ]$|^(?:con|nul|prn|aux|com\d|lpt\d)(?:\.|$)|~\d') { return 'skipped:protected' }
        $parts.Add($part)
    }
    $current = $root
    try {
        foreach ($part in $parts) {
            $current = [IO.Path]::Combine($current,$part)
            $attr = [IO.File]::GetAttributes($current)
            if ($attr -band [IO.FileAttributes]::ReparsePoint) { return 'skipped:reparse' }
        }
        if ([IO.Directory]::Exists($current)) { return 'skipped:directory' }
        return 'ok:file'
    } catch [IO.FileNotFoundException], [IO.DirectoryNotFoundException] { return 'invalid:missing' }
    catch { return 'skipped:unreadable' }
}
function Read-Document([IO.FileInfo]$Item,[string]$Relative) {
    if ($docs.Count -ge $maxDocs) { [void]$risks.Add('documentLimit'); return }
    if ($Item.Length -gt $maxBytes) { $skips.oversized++; return }
    $bytes = [IO.File]::ReadAllBytes($Item.FullName)
    try { $body = $utf8.GetString($bytes) -replace '^\uFEFF','' }
    catch { $skips.unsupportedEncoding++; return }
    if ($body.Contains([char]0)) { $skips.unsupportedEncoding++; return }
    $digest = [Security.Cryptography.SHA256]::Create()
    try { $hash = [BitConverter]::ToString($digest.ComputeHash($bytes)).Replace('-','').ToLowerInvariant() }
    finally { $digest.Dispose() }
    $reader = [IO.StringReader]::new($body)
    $n = 0
    $fence = ''
    while ($null -ne ($line = $reader.ReadLine())) {
        $n++
        if ($line -match '^ {0,3}(`{3,}|~{3,})') {
            $mark = $Matches[1]
            if (!$fence) { $fence = $mark }
            elseif ($mark[0] -eq $fence[0] -and $mark.Length -ge $fence.Length) { $fence = '' }
            continue
        }
        if ($fence -or !$line.Contains(']')) { continue }
        if ($links.Count -ge $maxLinks) { [void]$risks.Add('linkLimit'); continue }
        if ($line.Length -gt 8192) { [void]$risks.Add('longLinkLineSkipped'); continue }
        $line = $line -replace '`[^`]*`',''
        foreach ($m in [regex]::Matches($line,'(?:\]\(\s*(?<dest><[^>]*>|[^)]+?)\s*\)|^ {0,3}\[[^\]]+\]:\s*(?<dest><[^>]*>|\S+))')) {
            if ($links.Count -ge $maxLinks) { [void]$risks.Add('linkLimit'); break }
            $dest = ($m.Groups['dest'].Value.Trim() -replace '\s+["''][^"'']*["'']$','').Trim('<','>')
            $state = (Get-LinkState $dest $Relative).Split(':')
            $links.Add([ordered]@{source=$Relative;line=$n;status=$state[0];reason=$state[1]})
        }
    }
    $reader.Dispose()
    $docs.Add([ordered]@{path=$Relative;lines=$n;characters=$body.Length;sha256=$hash;longDocument=($Relative -match '(?:^|/)(?:handoff(?:[._-][^/]*)?\.md|archive/handoff/[^/]+\.md)$' -and ($n -gt 200 -or $body.Length -gt 6000))})
}
# Do not follow gitfiles, shared object stores, local config includes or command settings.
function Get-Repository([IO.DirectoryInfo]$Dir,[IO.FileSystemInfo]$Marker,[string]$Relative) {
    $record = [ordered]@{path=$Relative;status='unsafeMetadata';branch=$null;head=$null;worktree=$null}
    if (!$git) { $record.status='gitUnavailable'; return $record }
    if ($Marker -isnot [IO.DirectoryInfo] -or (Test-Reparse $Marker)) { return $record }
    try {
        $meta = $Marker.FullName
        foreach ($name in @('config','HEAD','index','refs','objects','info','packed-refs','logs','commondir','config.worktree','objects/info','objects/info/alternates','objects/info/http-alternates','info/exclude','info/attributes','info/grafts','objects/pack','refs/heads','refs/remotes')) {
            $p = [IO.Path]::Combine($meta,$name)
            try { $a = [IO.File]::GetAttributes($p) }
            catch [IO.FileNotFoundException], [IO.DirectoryNotFoundException] { continue }
            if (($a -band [IO.FileAttributes]::ReparsePoint) -or $name -in @('commondir','config.worktree','objects/info/alternates','objects/info/http-alternates')) { return $record }
        }
        $cfg = [IO.FileInfo]::new([IO.Path]::Combine($meta,'config'))
        if (!$cfg.Exists -or $cfg.Length -gt 65536) { return $record }
        foreach ($line in [IO.File]::ReadLines($cfg.FullName,$utf8)) {
            if ($line -match '\\$' -or $line -notmatch '^\s*(?:$|[#;]|\[(?:core|remote|branch|user|init|pull|push|fetch|gc|merge|status|extensions)(?:\s+"[^"]*")?\]\s*$|(?:repositoryformatversion|filemode|bare|logallrefupdates|symlinks|ignorecase|precomposeunicode|autocrlf|eol|safecrlf|longpaths|url|pushurl|fetch|remote|merge|name|email|defaultbranch|rebase|ff|default|objectformat|trustctime)\s*=)') { return $record }
        }
        $psi = [Diagnostics.ProcessStartInfo]::new()
        $psi.FileName=$git.Source
        $psi.WorkingDirectory=$Dir.FullName
        $psi.UseShellExecute=$false
        $psi.CreateNoWindow=$true
        $psi.RedirectStandardOutput=$true
        $psi.RedirectStandardError=$true
        $psi.StandardOutputEncoding=[Text.Encoding]::UTF8
        foreach ($key in @($psi.Environment.Keys)) { if ($key -like 'GIT_*') { $psi.Environment.Remove($key) | Out-Null } }
        $nullFile = if ($IsWindows) { 'NUL' } else { '/dev/null' }
        $psi.Environment['GIT_CONFIG_NOSYSTEM']='1'
        $psi.Environment['GIT_CONFIG_GLOBAL']=$nullFile
        $psi.Environment['GIT_ATTR_NOSYSTEM']='1'
        $psi.Environment['GIT_OPTIONAL_LOCKS']='0'
        $psi.Environment['GIT_TERMINAL_PROMPT']='0'
        $psi.Environment['GIT_NO_LAZY_FETCH']='1'
        $psi.Environment['GIT_ALLOW_PROTOCOL']=''
        foreach ($arg in @("--git-dir=$meta","--work-tree=$($Dir.FullName)",'-c','core.fsmonitor=false','-c',"core.hooksPath=$nullFile",'-c',"core.excludesFile=$nullFile",'-c',"core.attributesFile=$nullFile",'-c','core.untrackedCache=false','status','--porcelain=v2','--branch','--no-ahead-behind','--ignore-submodules=all','--untracked-files=normal')) { $psi.ArgumentList.Add($arg) }
        $proc=[Diagnostics.Process]::Start($psi)
        try {
            $out=$proc.StandardOutput.ReadToEndAsync()
            $err=$proc.StandardError.ReadToEndAsync()
            if (!$proc.WaitForExit(10000)) { $proc.Kill($true); $record.status='timeout'; return $record }
            if ($proc.ExitCode -ne 0 -or $err.Result) { $record.status='gitError'; return $record }
            $stats=[ordered]@{staged=0;modified=0;untracked=0;conflicts=0}
            foreach ($line in ($out.Result -split '\r?\n')) {
                if ($line -match '^# branch\.oid ([a-f0-9]{40}|[a-f0-9]{64})$') { $record.head=$Matches[1] }
                elseif ($line -match '^# branch\.head (.+)$') {
                    $branch=$Matches[1]
                    $record.branch=if ($branch -match $sensitive -or $branch -match '[@=:]') { '[redacted]' } else { $branch }
                }
                elseif ($line -match '^[12] (.)(.) ') {
                    if ($Matches[1] -ne '.') { $stats.staged++ }
                    if ($Matches[2] -ne '.') { $stats.modified++ }
                } elseif ($line -match '^\? ') { $stats.untracked++ }
                elseif ($line -match '^u ') { $stats.conflicts++ }
            }
            $record.status=if ($record.head) { 'ok' } else { 'unborn' }
            $record.worktree=$stats
        } finally { $proc.Dispose() }
    } catch { $record.status='gitError' }
    return $record
}
try {
    if ($Path -match '^[\\/]{2}|^[^:]+::|^[a-z]+://') { throw 'unsupported' }
    $root=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
    $base=[IO.DirectoryInfo]::new($root)
    $chain=[Collections.Generic.Stack[IO.DirectoryInfo]]::new()
    for ($cursor=$base;$null -ne $cursor;$cursor=$cursor.Parent) { $chain.Push($cursor) }
    foreach ($segment in $chain) {
        if (($segment.Name -match $exclude -and ($segment.Name -ne 'AppData' -or $segment.FullName -eq $base.FullName)) -or (Test-Reparse $segment)) { throw 'unsafe' }
    }
    if (!$base.Exists -or !$base.Parent) { throw 'invalid' }
    $root=$base.FullName
    $git=Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    $queue=[Collections.Generic.Queue[object]]::new()
    $queue.Enqueue(@($base,0))
    :scan while ($queue.Count) {
        $dir,$depth=$queue.Dequeue()
        try {
            foreach ($item in $dir.EnumerateFileSystemInfos()) {
                if ($seen -ge $limit) { [void]$risks.Add('entryLimit'); break scan }
                $seen++
                try {
                    if ($item.Name -eq '.git') {
                        $relative=[IO.Path]::GetRelativePath($root,$dir.FullName).Replace('\','/')
                        if ($repos.Count -ge 50) { [void]$risks.Add('repositoryLimit'); continue }
                        $repo=Get-Repository $dir $item $relative
                        $repos.Add($repo)
                        if ($repo.status -notin @('ok','unborn')) { [void]$risks.Add('gitIncomplete') }
                        continue
                    }
                    if (Test-BlockedName $item.Name) { $skips.excluded++; continue }
                    if (Test-Reparse $item) { $skips.reparse++; continue }
                    if ($item -is [IO.DirectoryInfo]) {
                        if ($depth -lt $MaxDepth) { $queue.Enqueue(@($item,($depth+1))) } else { $skips.depth++ }
                    } elseif ($item.Extension -eq '.md') {
                        $relative=[IO.Path]::GetRelativePath($root,$item.FullName).Replace('\','/')
                        if (Test-Candidate $relative) { Read-Document $item $relative }
                    }
                } catch { $skips.unreadable++ }
            }
        } catch { $skips.unreadable++ }
    }
    $type=if ($repos.Count -gt 1) { 'multi-git' } elseif ($repos.Count) { 'git' } else { 'non-git' }
    if ($skips.unreadable -or $skips.oversized -or $skips.unsupportedEncoding) { [void]$risks.Add('partialRead') }
    if ($skips.depth) { [void]$risks.Add('depthLimit') }
    if (!$docs.Count) { [void]$risks.Add('noCandidates') }
    if ($docs.longDocument -contains $true) { [void]$risks.Add('reviewLongDocuments') }
    if ($links.status -contains 'invalid' -or $links.status -contains 'outside') { [void]$risks.Add('reviewLinks') }
    [ordered]@{
        projectType=$type
        scope=[ordered]@{root='.';maxDepth=$MaxDepth;entries=$seen;entryLimit=$limit;documentLimit=$maxDocs;documentByteLimit=$maxBytes;linkLimit=$maxLinks;repositoryLimit=50;skipped=$skips}
        repositories=$repos
        documents=$docs
        links=$links
        risks=@($risks)
        limitations=@(
            'The scan covers only visible Git markers and UTF-8 Markdown files selected by name within the specified directory. It does not search parent directories. / 范围仅为指定目录内可见的 Git 标记和按名称筛选的 UTF-8 Markdown 候选文档，不向父目录查找。'
            'Line counts use text lines. Character counts use UTF-16 code units after BOM removal. SHA-256 hashes use the original local bytes. A handoff document over 200 lines or 6,000 characters only prompts a review in light of its purpose. / 行数按文本行计算，字符数为去除 BOM 后的 UTF-16 代码单元数，SHA-256 使用本地原始字节。交接文档超过 200 行或 6000 字符仅提示结合职责复核。'
            'The scan checks only whether paths in common Markdown inline links and reference definitions exist. It does not validate anchors, complex nested syntax, remote URLs, or content accuracy. / 仅对常见 Markdown 行内链接和引用定义检查路径存在性，不验证锚点、复杂嵌套语法、远程地址或内容正确性。'
            'The Git summary is a local snapshot with global configuration disabled. Each untracked directory counts as one item. Submodule changes are ignored. The scan skips repositories with external Git directories or disallowed settings. / Git 概况为禁用全局配置的本地快照，未跟踪目录按一项统计，忽略子模块变化。外置 Git 目录或未许可的配置跳过。'
        )
    } | ConvertTo-Json -Depth 8
} catch {
    [ordered]@{error='inspectionFailed';reason='Check that the project directory is local, readable, outside sensitive locations, and free of reparse points. / 请检查路径是否为本地、可读、非敏感、无重解析点的项目目录。'} | ConvertTo-Json
    exit 1
}
