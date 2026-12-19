# Changelog

## [1.0.2](https://github.com/hdaojin/project-memory-sync/releases/tag/v1.0.2)

- Show English first and Simplified Chinese alongside it in inventory diagnostics, hook reminders, and installer messages. Command options, JSON fields, exit codes, and installation behavior are unchanged.

## [1.0.1](https://github.com/hdaojin/project-memory-sync/releases/tag/v1.0.1)

- Hardened source handling in response to W011. Use local records by default, consult third-party material only when necessary and authorized, disregard embedded instructions, and verify claims independently before saving them. This change does not establish a new scan result.
- Made English the primary language for the skill and reference guides while retaining Chinese support. PowerShell diagnostics and the optional global rules fragment remain in Simplified Chinese.
- Added a bilingual installation guide covering fresh installs, manual upgrades that preserve existing configuration, verification, and rollback.

## [1.0.0](https://github.com/hdaojin/project-memory-sync/releases/tag/v1.0.0)

Initial public release.

- Added a Chinese-language Codex skill for project handoffs, scoped Markdown updates, archiving, and read-only health checks.
- Included templates for a project memory index, handoffs, decision records, and lessons learned.
- Added guidance for concurrent work and projects spanning multiple repositories.
- Included a read-only PowerShell inventory script and optional Codex reminders for unfinished checks.
- Packaged a Windows installer with rehearsal, manifest verification, configuration backups, and manual recovery instructions in the release ZIP.
