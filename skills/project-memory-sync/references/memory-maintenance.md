# Maintenance and archiving

English and Chinese describe the same procedure. Follow it once. / 中英文为同一流程，只执行一次。

In routine work, tidy only affected passages, remove duplicate facts and repair confirmed broken references. At phase boundaries review handoffs, decision status, lessons and indexes. For a requested full review, apply the [health check](health-check.md) across the authorized scope. Before bulk migration, renaming or major restructuring, describe the impact and recovery plan and obtain confirmation.

## Rotate handoffs

Usually keep the latest 5–10 significant developments and every item in progress, blocked, awaiting review or pending acceptance. Exceeding either 200 lines or 6,000 characters only triggers review. Never truncate by count or date.

1. Check each item's completion and whether future work still depends on it. Separate unresolved parts of mixed entries first. Keep uncertain entries in the current handoff.
2. Follow existing archive locations and time conventions. Otherwise use `docs/archive/handoff/YYYY-MM.md` for the month the item closed. Confirm write scope covers both archive and handoff.
3. Check for duplicates, then append closed items to the archive with original dates, results, evidence and relationships intact. Reread and verify each item for completeness.
4. Recheck that nobody changed the original handoff passage before condensing archived material to essential summaries and valid references. Reread both ends and confirm open items remain and history is traceable. On any failure keep recoverable originals and report duplicates or incomplete work. Never delete history.

## Status and history

Use existing project terms. Where none exist, the following are optional. Documents need no blanket labeling.

| Status | When to use |
| --- | --- |
| Active | Confirmed and currently effective |
| Proposed | Awaiting a decision, with no force as a rule |
| Superseded | Explicitly replaced. Identify the successor |
| Deprecated | Discouraged for continued use. State remaining applicability |
| Archived | Historical reference only |
| Needs Review | Evidence missing, stale or conflicting. List points to verify |

When replacing an active ADR, preserve the original decision and rationale. Link the new record to the old and mark the successor in the old record. Keep the existing decision in force while a proposal is pending.

Combine conditions, evidence and exceptions for lessons with a shared root cause. Separate different causes of the same symptom. Label unconfirmed causes as hypotheses. If a single file becomes long and hard to search, consider splitting by topic under `docs/lessons-learned/`. Keep navigation at the original entry point and verify links. Confirm major restructuring first.

---

# 维护与归档

日常只整理本次涉及的段落，去除同一事实的重复表述并修复已核实的失效引用。阶段结束时复核交接、决策状态、经验和索引。用户主动要求全面审查时按 [健康检查](health-check.md) 覆盖整个获准范围。批量迁移、重命名或大规模重组前，先列明影响与恢复办法并取得确认。

## 交接轮换

交接通常保留最近 5–10 项重要进展，并保留全部仍在进行、阻塞、待复核和待验收事项。超过 200 行或 6,000 字符任一阈值只触发检查。不要按数量或日期截断记录。

1. 逐项核实是否已结束、是否仍是后续工作的必要依据。混合条目先分离未决部分。无法确认的条目留在当前交接。
2. 采用项目已有归档位置和时间口径。没有约定时按事项结束月份使用 `docs/archive/handoff/YYYY-MM.md`。确认写入范围同时覆盖归档和交接。
3. 先查重，再向归档追加已结束事项，保留原日期、结果、证据和关联关系。回读逐项核对完整性。
4. 再次确认交接原段未被他人改写，才将已归档的旧内容精简为必要摘要和有效引用。回读两端，确认未决项仍在、历史可追溯。任一步失败都保留可恢复的原记录，报告重复或未完成处，不删除历史。

## 状态与沿革

沿用项目已有状态词。缺少约定时可选用以下状态，不强制给所有文档加标签。

| 状态 | 使用条件 |
| --- | --- |
| Active | 已确认且当前有效 |
| Proposed | 尚待决定，不作为已生效规则 |
| Superseded | 已有明确替代记录，注明后继位置 |
| Deprecated | 已不建议继续使用，注明仍适用的边界 |
| Archived | 仅作历史追溯 |
| Needs Review | 证据不足、过期或相互冲突，列出待核实点 |

变更已生效的 ADR 时保留原决定与理由，新记录指向旧记录，旧记录标注替代关系。提案尚未生效时保留原有效决定。

同一根因的经验合并条件、证据与例外。相同现象由不同原因导致时分条记录。根因未确认时明确保留假设性质。单文件过长且难检索时，可按主题拆至 `docs/lessons-learned/`，保留原入口导航并核对链接。涉及大规模重组时先确认。
