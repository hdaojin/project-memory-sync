# Multiple repositories and non-Git projects

English and Chinese describe the same procedure. Follow it once. / 中英文为同一流程，只执行一次。

Establish boundaries from user-specified paths, project entry points, directory rules and explicit dependencies. Adjacent directories, matching filenames or a common parent alone cannot establish one project. If uncertain, start with local read-only checks and clarify scope before writing across projects.

## Check each relevant repository separately

Run these read-only commands in identified directories, substituting the actual path for `<directory>`.

```text
git -C "<directory>" rev-parse --show-toplevel
git -C "<directory>" branch --show-current
git -C "<directory>" rev-parse --verify HEAD
git -C "<directory>" status --short --branch
```

Record each root, branch, HEAD, working tree changes and relevance to the task. If the branch is blank, check for detached HEAD. Empty repositories may have no commits. Distinguish permission errors from non-Git directories. Leave trust settings, branch selection and working tree contents untouched during inspection. Recheck affected repositories and target files before writing.

## Place information at the appropriate level

- Keep cross-project conventions, dependencies, integration status and authoritative entry points at platform level. Record implementation, verification and handoffs within each subproject. Connect levels with links or stable identifiers and follow the existing direction of maintenance.
- Edit only authorized repositories and files. If sibling or platform documentation needs follow-up, report the target, impact and recommendation without automatically syncing it. Never create top-level context or a Git repository automatically when a unified entry point is missing.
- For non-Git projects, compare directories, material versions, revision times and available content fingerprints. For courses, competitions, documents and labs, identify source versions and actual deliverables. Never invent missing Git information.
- Report checked, changed, unvisited and coordination-dependent areas by repository. Verification in one repository supports conclusions only for that repository.

---

# 多仓与非 Git 项目

先用用户指定路径、项目入口、目录规则和明确的依赖关系判断工作边界。多个相邻目录、同名文件或共同的父目录不足以证明它们属于同一项目。边界不清时先做局部只读核对，涉及跨项目写入前澄清范围。

## 每个相关仓库单独核对

在已识别的相关目录运行只读命令，将 `<目录>` 换为实际路径。

```text
git -C "<目录>" rev-parse --show-toplevel
git -C "<目录>" branch --show-current
git -C "<目录>" rev-parse --verify HEAD
git -C "<目录>" status --short --branch
```

逐库记录根目录、分支、HEAD、工作区变化及其与本次任务的关系。分支为空时检查是否处于分离 HEAD 状态。空仓库可能尚无提交。权限错误与非 Git 目录分别说明，不更改信任配置、切换分支或清理工作区。写前复核受影响仓库及目标文件。

## 分层选址

- 平台层记录跨项目约定、依赖、集成状态与权威入口。子项目层记录各自实现、验证和交接。跨层用链接或稳定标识关联，遵循既有的维护方向。
- 只修改获准的仓库和文件。发现兄弟仓或平台说明需跟进时，报告目标、影响和建议，不自动同步过去。顶层缺少统一入口时不自动创建顶层上下文或 Git 仓库。
- 非 Git 项目按目录、资料版本、修订时间和可用的内容指纹核对变化。对课程、赛事、文档或实验材料，明确所据版本和实际交付物，缺失的 Git 信息无需补造。
- 分仓汇报已核对、已修改、未访问和待协同的范围。单仓验证仅支持该仓对应结论。
