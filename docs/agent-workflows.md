# Agent roles and handoffs

Delegate when separate context or independent work improves the result. Assign each agent one bounded question and give it the applicable brief.

| Role | Scope | Return |
| --- | --- | --- |
| [Explorer](../.agents/agents/explorer.md) | Read-only caller or history trace | Entry points, execution context, consumers, and evidence gaps |
| [Worker](../.agents/agents/worker.md) | Named files for an agreed change | Changed files, checks, and integration needs |
| [Contract reviewer](../.agents/agents/contract-reviewer.md) | Read-only review of locality, caller, and payload compatibility | Concrete consequences with source links |
| [Recovery reviewer](../.agents/agents/recovery-reviewer.md) | Read-only review of lifecycle ordering and cleanup | Trigger, failure sequence, and remaining state |

Include the revision and relevant working-tree diff, scope, compatibility constraints, checks, and a stopping point. Assign workers disjoint files. The coordinator checks the findings against source and owns final integration and verification.

## SQF source navigation

Use `rg` to find `PREP(name)` in `XEH_prep.sqf`, `fnc_name.sqf`, and the `FUNC`, `EFUNC`, `QFUNC`, or expanded `OCAP_*_fnc_*` spellings. Search for public CBA settings and events by both their macro form and expanded string. For a remote path, trace the target, sender validation, locality, join-in-progress installation, and removal. For extension calls, search for the exact `:RESOURCE:ACTION:` string in both repositories and verify any callback and playback consumer separately.

## Discovery

Keep shared instructions in [AGENTS.md](../AGENTS.md) and briefs and skills in [`.agents/`](../.agents). Claude Code imports the shared guide through [CLAUDE.md](../CLAUDE.md). Validate relative links, skill frontmatter, and `git diff --check` when editing the guidance.
