---
name: ocap-addon-contract-review
description: Review OCAP Arma 3 addon changes that affect remote submissions, public CBA events or settings, extension commands, or playback payloads.
---

Use [Maintainer context](../../../docs/maintainer-context.md) to trace the changed boundary. For remote submissions, check the actual sender, object locality, join-in-progress behavior, and server or listen-host path. For public CBA or extension changes, check names, argument positions and types, defaults, callbacks, and downstream frame or event consumers. Report the triggering call, changed behavior, compatibility impact, and the [case](../../../docs/testkit.md) that verifies it.
