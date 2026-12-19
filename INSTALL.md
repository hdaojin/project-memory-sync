# Project Memory Sync 1.0.2

[简体中文](#项目记忆同步-102)

**Check the layout first.** In the repository or a GitHub source archive, the skill lives in `skills/project-memory-sync/` and `setup/` is for review. Run the installer only from the extracted [release ZIP](https://github.com/hdaojin/project-memory-sync/releases/tag/v1.0.2), where this guide, `SHA256SUMS.txt`, `project-memory-sync/`, and `setup/` are siblings.

Full setup uses Windows and PowerShell 7.6 as a regular user. The scripts need no network, database, or third-party runtime libraries. The portable Markdown skill and references use English primarily and support Chinese. PowerShell diagnostics and hook reminders show English first, followed by Simplified Chinese. The optional global rules fragment remains in Chinese.

## Fresh installation

1. Verify the publisher and compare the ZIP's SHA-256 with the release checksum before extracting it into a new writable local directory. From the download directory, run the following commands. Checksums and the internal manifest establish file consistency only.

```powershell
$zip = 'project-memory-sync-v1.0.2.zip'
$expected = ((Get-Content -LiteralPath "$zip.sha256" -Raw) -split '\s+')[0]
if ((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $expected) { throw 'SHA-256 mismatch' }
Expand-Archive -LiteralPath $zip -DestinationPath .\pms-1.0.2 -ErrorAction Stop
Set-Location .\pms-1.0.2
```

2. Review `setup/AGENTS.fragment.md`, `setup/hooks.example.json`, `setup/install.ps1`, and both scripts in `project-memory-sync/scripts/`. Confirm that `pwsh.exe` is available. To rehearse, optionally run the following command. It creates a simulated profile under `../qa/trial-*/`.

```powershell
pwsh -NoProfile -File .\setup\install.ps1 -Rehearse
```

3. For a fresh user-level installation, run the following command separately.

```powershell
pwsh -NoProfile -File .\setup\install.ps1
```

The installer verifies `SHA256SUMS.txt`, backs up configuration, and installs to `~/.agents/skills/project-memory-sync/`. In `CODEX_HOME` (default `~/.codex`), it appends the rules to `AGENTS.md` and merges one command each for `UserPromptSubmit` and `Stop` into `hooks.json`, substituting the absolute local script path. It stops on duplicate skills, rules, hooks, or a user-level `AGENTS.override.md`. Use UTF-8 rules and standard JSON. Existing JSON is reformatted. Merge manually if you need to preserve comments or nonstandard JSON.

Keep the printed backup path under `../backup/project-memory-sync-<timestamp>-<random>/`. The file `before.json` records which originals existed and `verified.json` records hashes after successful writes. Backups may contain personal information. Keep them private and local.

## Existing installations and migration

The installer is for fresh installations only. To upgrade manually, close active sessions and back up the installed skill, rules, and hooks outside all skill discovery paths. Verify the release and compare it with your installed copy. Prepare the replacement separately, merge any local customizations, then move the old skill outside discovery and put the new skill at the same path. Preserve the existing `AGENTS.md` and `hooks.json`. Check that any existing commands still point to the reviewed script. If verification fails, move the new copy aside and restore the saved skill.

For skill-only migration, copy just the `project-memory-sync/` directory into a supported skill root. Leave personal memory, accounts, credentials, project data, and old global configuration behind. Avoid duplicate installations. Never paste the literal `__PMS_COMMAND__` placeholder into active configuration.

## Verify the installation

Open a new local Codex session and look for `project-memory-sync` in `/skills` or the skill picker. Restart if needed. For full setup, inspect both events in the CLI's `/hooks` view. Review each path, command, and source before trusting it. Untrusted hooks are skipped.

Both scripts run locally. The read-only `inspect-memory.ps1` lists candidate documents and Git state. The reminder script `memory-hook.ps1` keeps short-lived turn markers in `project-memory-sync-v1` under the user temp directory and removes its own state older than seven days on subsequent registrations. It can request one follow-up per registered, unfinished turn. It does not edit project documents. Manual checks work without hooks.

Try the following in a fresh session in a disposable project.

> Use $project-memory-sync to check this project's memory health. Report missing evidence and unresolved work. Do not edit files.

In a separate writable practice project, allow a handoff update. Read the actual files and check pending work and the scope of verification. Ask a new session to resume the previous task. Check skill discovery, script execution, and actual client hook triggering separately. Configuration alone cannot prove execution.

## Restore previous settings

Close active sessions and save the current files. Compare actual SHA-256 hashes with `before.json` and `verified.json`. Preserve later edits by merging manually.

1. Disable the two skill hooks first. Restore a backed-up `hooks.json` only if unchanged since installation. If the file was newly created and contains only those two entries, rename it to `hooks.json.pms-disabled` if that name is unused. Otherwise remove only the two skill commands.
2. Restore the original `AGENTS.md` if it existed and has no later changes. Otherwise remove only the section added from `setup/AGENTS.fragment.md`.
3. Move the skill to a private backup outside discovery paths. Restart Codex and check other skills and rules. No permissions, Git history, or application reset is required.

After an interrupted installation, inspect the backup and actual files before retrying. See the official guides for [skills](https://learn.chatgpt.com/docs/build-skills), [AGENTS.md](https://learn.chatgpt.com/docs/agent-configuration/agents-md), and [hooks](https://learn.chatgpt.com/docs/hooks).

---

# 项目记忆同步 1.0.2

**先核对目录结构。** 仓库及 GitHub 自动生成的源码包中，技能位于 `skills/project-memory-sync/`，`setup/` 供审阅。仅在解压后的[正式发布包](https://github.com/hdaojin/project-memory-sync/releases/tag/v1.0.2)中运行安装器。包内本说明、`SHA256SUMS.txt`、`project-memory-sync/` 和 `setup/` 应位于同一级目录。

完整安装适用于 Windows 和 PowerShell 7.6。Markdown 技能可单独迁移，技能说明和参考文档以英文为主，支持中文。PowerShell 诊断和 Hook 提醒先显示英文，随后附简体中文。可选的全局规则片段仍为中文。脚本无需联网、数据库或第三方运行库。请在普通用户权限下操作。

## 首次安装

1. 先核对发布者身份及 ZIP 的 SHA-256，再解压到本机可写的新目录。可使用上方英文部分的校验和解压命令。查看 `setup/AGENTS.fragment.md`、`setup/hooks.example.json`、`setup/install.ps1` 和两个技能脚本。内部清单只能帮助核对文件一致性。
2. 在包含本说明文件的目录打开 PowerShell 7，确认 `pwsh.exe` 可用。下列第一条命令可选，演练只在上一级目录的 `qa/trial-…` 内生成一套模拟配置。第二条才执行用户级安装。

```powershell
pwsh -NoProfile -File .\setup\install.ps1 -Rehearse
pwsh -NoProfile -File .\setup\install.ps1
```

3. 安装器核对 `SHA256SUMS.txt`，先备份全局配置，再将技能写入 `~/.agents/skills/project-memory-sync/`。它向 Codex 主目录的 `AGENTS.md` 追加项目记忆规则，在 `hooks.json` 中为 `UserPromptSubmit` 和 `Stop` 各追加一条命令，并使用本机绝对脚本路径替换示例占位符。Codex 主目录默认是 `~/.codex`，若设置了 `CODEX_HOME` 则按该目录安装。遇到同名技能、同名规则、同名 Hook 或用户级覆盖文件 `AGENTS.override.md`会停止。安装器面向 UTF-8 规则文件及标准 JSON。已有 Hook 配置会按原对象合并、重新排版。如有自定义注释或非标准 JSON，请改用人工合并。
4. 保留输出的备份路径。备份位于解压目录上一级的 `backup/project-memory-sync-时间-随机号/`，其中 `before.json` 标明原文件是否存在，`verified.json` 标明成功写入后的校验值。原有配置可能含个人信息，应留在本机，切勿随本包分发。
5. 新开本地 Codex 会话，在 CLI 输入 `/hooks`，逐条核对两个事件的脚本路径、命令和来源，只信任自己已审阅的定义。未信任时相应 Hook 会跳过。可从 `/skills` 或技能选择器查找 `project-memory-sync`。若客户端尚未刷新，重启后再次检查。

两个脚本只从本机执行。`inspect-memory.ps1` 只读盘点候选文档和 Git 概况。`memory-hook.ps1` 按轮次在用户临时目录 `project-memory-sync-v1` 保存短期标记，在后续登记时清理超过七天的自有状态。它不直接修改项目文档。Hook 只对已登记且未完成检查的轮次最多请求一次补查。没有可用 Hook 时，仍可使用技能手动完成检查。

## 已有用户手动升级

安装器仅适用于新装。先退出活动会话，把已安装的技能、规则和 Hook 配置备份到所有技能扫描范围以外。核对发布包后，对比新旧内容，在独立目录准备新版并合并本地定制。将旧技能移出扫描范围，再把新版放到原路径。保留现有 `AGENTS.md` 和 `hooks.json`，核对已有命令仍指向审阅过的脚本。若验收失败，将新版移出扫描范围并恢复旧技能。

## 快速验收

在独立测试目录的新会话中输入以下请求。

> 使用 $project-memory-sync 检查这个项目的记忆健康状况，只读，不要修改文件。

再用一个允许写入的练习项目测试交接，核实文件实际内容、未解决事项和验证范围。在另一新会话说“继续上次任务”，检查是否能接续。技能识别、脚本测试和客户端实际触发是三项不同的检查。仅看到配置文件不代表 Hook 已运行。

## 迁移与恢复

只需通用技能时，单独复制 `project-memory-sync` 目录到新环境支持的技能根目录。无需复制个人记忆、账号、认证、项目数据或整份旧的全局配置。不要同时在两处安装同名技能。请勿把 `__PMS_COMMAND__` 原样放入有效配置。

要恢复旧设置，先退出使用中的会话并备份当前文件。比较 `before.json`、`verified.json` 和实际 SHA-256。若安装后又有修改，人工合并，保留无关配置。

1. 先禁用两个属于本技能的 Hook。若先前已有 `hooks.json` 且此后未改，可用备份原件恢复。若先前没有且只有本次新增的两条，确认目标名称未被占用后，可将该文件改名保存为 `hooks.json.pms-disabled`。存在其他条目时只移除指向本技能的两条命令。
2. 同样核对 `AGENTS.md`。安装后未变且有原件时恢复原件，否则只移除与 `setup/AGENTS.fragment.md` 对应的新增段落。
3. 将技能目录移至技能扫描范围以外的个人备份位置，重新启动 Codex，确认其他规则和技能仍可使用。无须调整权限、修改 Git、清空历史或重置应用。

安装若中断，按输出的备份目录及磁盘实际内容检查已落地步骤，勿直接覆盖或重复安装。官方说明见 [技能](https://learn.chatgpt.com/docs/build-skills)、[AGENTS.md](https://learn.chatgpt.com/docs/agent-configuration/agents-md) 与 [Hooks](https://learn.chatgpt.com/docs/hooks)。
