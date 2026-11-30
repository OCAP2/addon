# OCAP Arma 3 addon agent guide

Start with [Contributing](CONTRIBUTING.md). Use [Maintainer context](docs/maintainer-context.md) to trace an SQF contract, failure path, or guard and [Comment hygiene](docs/comment-hygiene.md) for comment edits.

- Preserve server ownership of recording state. Trace client submissions and join-in-progress behavior through the actual producers and receivers. Preserve sender, object-owner, and curator checks where they apply, including on a listen server.
- Follow the [recording lifecycle](docs/recording-lifecycle.md) for extension readiness, registration, pause, save, discard, and restart. Preserve callback correlation, frame numbering, and cleanup of per-recording handlers and state.
- Preserve [extension commands](addons/extension/fnc_sendData.sqf), positional arguments, defaults, and event payloads used by existing missions, extension releases, and playback. The web server stores native v2 as protobuf and generates v1 JSON on demand for downloads.
- Follow the existing SQF and CBA conventions in [Contributing](CONTRIBUTING.md#sqf-and-cba). Use [player detail tracking](docs/player-detail-tracking.md) for settings, localization, and optional integration behavior.
- Inspect the working tree before editing and preserve local changes. Use disposable missions, synthetic player data, and isolated storage for [local cases](docs/testkit.md). Match [HEMTT CI](.github/workflows/build.yml) and aim to cover every changed success and failure path. Record which runtime cases ran and which still need Arma 3.

## Agent workflows

Use [roles and handoffs](docs/agent-workflows.md) for independent exploration, a disjoint implementation assignment, or a fresh review of a consequential change. The coordinator owns integration and final verification.

| Skill | Use when |
| --- | --- |
| [ocap-addon-context-recovery](.agents/skills/ocap-addon-context-recovery/SKILL.md) | Recover why a compatibility, locality, or lifecycle rule exists |
| [ocap-addon-contract-review](.agents/skills/ocap-addon-contract-review/SKILL.md) | Review network locality, mission APIs, or extension and playback payloads |
| [ocap-addon-local-verification](.agents/skills/ocap-addon-local-verification/SKILL.md) | Select HEMTT checks and in-game acceptance cases |
| [ocap-addon-testkit](.agents/skills/ocap-addon-testkit/SKILL.md) | Run the existing SQF regression cases |
