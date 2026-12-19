# Collaboration and concurrent edits

English and Chinese describe the same procedure. Follow it once. / 中英文为同一流程，只执行一次。

The primary agent maintains shared handoffs, indexes, decisions and lessons for a task. Subagents report their scope, actual changes, evidence locations, verification results, open items and suggested updates. The primary agent checks and merges these reports to prevent competing overwrites.

## Before and after editing

1. On first read, capture the file baseline, target passage and adjacent headings. Compare a content fingerprint or the original text. Git HEAD alone misses uncommitted changes.
2. Reread before writing. If unchanged, edit only the target passage. If other sections changed, relocate the passage in the latest text and recheck its meaning. If a planned new file now exists, reassess it as an existing file.
3. Pause the affected portion if the same passage changed, a heading is ambiguous or facts conflict. Preserve others' work, check current evidence and ask the user to decide if needed. Never overwrite the entire file or restore an old copy over someone else's edits.
4. Reread and inspect the diff. If another edit landed during the write, stop overwriting and report the locations, applied changes and remaining differences. Optimistic checks cannot guarantee mutual exclusion across sessions or atomic success across files.

## Handling problems

- **Continue** when missing optional material or broken links leave conclusions intact. Record blind spots and continue independent work.
- **Pause affected items** for missing permissions, write failures, concurrent conflicts or inconsistent evidence. Keep verified results and report unsynced facts and recovery steps.
- **Stop related operations immediately** for a wrong target, unauthorized access, exposure of sensitive material or possible history loss. Halt related writes and distribution, explain the risk and wait for necessary authorization or correction.

Report task and sync outcomes separately. If documentation fails, first check whether the original task took effect. Never repeat an operation just to recreate its record.

---

# 协作与并发写入

同一任务由主智能体统一维护共享交接、索引、决策与经验。子智能体返回所负责范围、变更事实、证据位置、验证结果、未决事项和建议更新点。主智能体核对后合并，避免多个执行者各自覆盖同一份记录。

## 写前与写后核对

1. 首读时保留目标文件版本依据、目标段落及相邻标题。可用内容指纹或原文比较。只看 Git HEAD 无法发现未提交修改。
2. 写前重读。文件未变化时只改目标段落。其他段落发生变化时，以新内容为基础重新定位并核对语义。新文件若已出现，先按已有文件重新判断。
3. 同一段落发生变化、标题无法唯一定位或事实冲突时，暂停冲突部分。保留对方修改，核实最新证据，必要时请用户裁决。不整文件覆盖，不以旧副本回滚他人改动。
4. 写后回读并查看差异。若发现写入期间另有修改，停止继续覆盖，说明涉及位置、已落地内容与待合并差异。乐观检查不能保证跨会话互斥，也不能保证多文件同时成功。

## 异常处理

- **可继续**。可选材料缺失或局部链接失效且不影响结论时，记录盲区并继续独立部分。
- **局部暂停**。权限不足、写入失败、并发冲突或证据不一致时，暂停受影响项，保留已验证成果，报告尚未同步的事实和恢复步骤。
- **立即停止相关操作**。发现目标错误、越权、敏感信息扩散或可能丢失历史时，停止相关写入与传播，说明风险并等待必要的授权或纠正。

任务执行与同步状态分别报告。文档写入失败时，先查证原任务是否已生效，不重复执行原操作来补写记录。
