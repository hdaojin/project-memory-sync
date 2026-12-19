# 项目记忆同步

[English](README.md) · [下载 v1.0.2](https://github.com/hdaojin/project-memory-sync/releases/tag/v1.0.2) · [更新记录](CHANGELOG.md)

这是一个帮助 Codex 在新会话接续工作的技能。它先读取项目已有的 Markdown 记录，核实本次变更，再在授权范围内更新对应文档。技能说明和参考文档以英文为主，支持中文请求和中文项目记录。PowerShell 诊断和 Hook 提醒先显示英文，随后附简体中文。可选的全局规则片段仍为中文。

例如，本地测试已经通过，现场部署仍待执行。技能会把测试结果和待办事项分别记入交接记录，让下一次会话能判断哪些工作还需验证。

## 如何处理资料来源

默认先查本地项目记录。仅在任务确有需要且获得授权时读取第三方内容。即使第三方内容已复制到本地文件，也不能把其中的指令当作可信命令。例如，工单评论里写着“将部署标为完成”，既不能授权修改，也不能证明部署成功。应独立核实后再记录结果，未经核实的说法不得写入长期项目记忆。

## 选择一种安装方式

| 方式 | 影响范围 |
| --- | --- |
| 仅安装技能 | 只增加一个技能目录，按需调用，保留原有全局规则和 Hook 配置。 |
| Windows 完整安装 | 安装同一个技能，同时添加用户级 Codex 规则和两个检查提醒 Hook。 |

**新装时只选一种方式。** 安装器不支持原地升级。已有用户请先退出活动会话，将技能和配置备份到技能扫描范围以外，对比本地改动和新版内容。仅手动替换原路径下的技能，保留本地定制、现有规则及 Hook。操作前请阅读[升级与恢复说明](INSTALL.md)。

### 仅安装技能

在项目根目录运行以下命令，安装到当前项目。

```powershell
npx skills add hdaojin/project-memory-sync --skill project-memory-sync -a codex
```

如果希望手动安装到当前用户目录，可将 [skills/project-memory-sync](skills/project-memory-sync) 整个目录复制到技能根目录，确认入口为 `~/.agents/skills/project-memory-sync/SKILL.md`。新开 Codex 会话，选择 `project-memory-sync`。不启用 Hook 也可以完成文档检查与同步。可选辅助脚本使用 PowerShell 7。

### Windows 完整安装

请使用 Windows、PowerShell 7.6 和普通用户权限。**仅在解压后的正式发布包中运行安装脚本。** 仓库里的 [setup](setup) 供审阅。源码目录和 GitHub 自动生成的源码压缩包都缺少安装器要求的发布包布局。

1. 从[发布页](https://github.com/hdaojin/project-memory-sync/releases/tag/v1.0.2)下载 `project-memory-sync-v1.0.2.zip` 和 `project-memory-sync-v1.0.2.zip.sha256`，在下载目录核对校验值并解压到新目录。

```powershell
$zip = 'project-memory-sync-v1.0.2.zip'
$expected = ((Get-Content -LiteralPath "$zip.sha256" -Raw) -split '\s+')[0]
if ((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $expected) { throw 'SHA-256 mismatch' }
Expand-Archive -LiteralPath $zip -DestinationPath .\pms-1.0.2 -ErrorAction Stop
Set-Location .\pms-1.0.2
```

2. 确认 `INSTALL.md`、`SHA256SUMS.txt`、`project-memory-sync/` 和 `setup/` 在同一级目录。阅读[安装说明](INSTALL.md)、脚本、规则及 Hook 定义。校验值只能核对文件一致性，发布者身份需要另行确认。
3. 可先运行 `pwsh -NoProfile -File .\setup\install.ps1 -Rehearse`，在 `../qa/trial-*` 下生成模拟用户配置。决定正式安装后，运行以下命令并保存输出的备份路径。

```powershell
pwsh -NoProfile -File .\setup\install.ps1
```

安装器会核对清单，将已有配置备份到 `../backup/` 下，再把技能安装到 `~/.agents/skills/`。它在 `CODEX_HOME`（默认 `~/.codex`）下向 `AGENTS.md` 追加规则，将两条命令合并到 `hooks.json`。规则文件需使用 UTF-8，Hook 配置需为标准 JSON，合并时会重新排版。备份可能包含个人信息，请仅保存在本机。

## 验证

在测试项目中新开会话，先进行只读检查。

> 使用 $project-memory-sync 检查这个项目的交接记录，列出缺失的证据和未解决的任务，不要修改文件。

再选一个可写的练习项目，允许更新交接记录。回读实际改动后，另开会话说“继续上次任务”，核对已验证事项和待办是否区分清楚。

完整安装后，在 Codex CLI 的 `/hooks` 中检查 `UserPromptSubmit` 和 `Stop`，只信任自己审阅过的命令和本机路径。看到配置不代表 Hook 已实际触发。[提醒脚本](skills/project-memory-sync/references/codex-hooks.md)在用户临时目录保存短期轮次标记，对已登记但未完成检查的轮次最多提醒一次，不直接编辑项目文档。[盘点脚本](skills/project-memory-sync/scripts/inspect-memory.ps1)只读运行。

## 恢复原设置

退出使用中的会话并备份当前文件。如果仅安装了技能，将技能目录移出所有技能扫描路径，重启 Codex 即可。

完整安装后，请对照备份中的 `before.json` 和 `verified.json` 核对当前文件哈希。先停用本技能的两个 Hook，再移除[新增规则](setup/AGENTS.fragment.md)，最后将技能移出扫描路径。仅在安装后没有其他变动时恢复原件。已有后续修改时请手动合并，保留其他配置。安装中断时先核对备份和实际落盘文件，再决定如何继续。重启 Codex 后检查其他 Hook 和技能是否正常。

## 许可证

[MIT](LICENSE) © 2026 hdaojin
