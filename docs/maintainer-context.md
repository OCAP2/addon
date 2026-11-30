# Maintainer context

For a contract or recovery change, trace the triggering event, machine and scheduler context, state owner, consumer, and observable result. Use owning-file history to check why a guard exists and the [local case catalog](testkit.md) to find verification.

| Boundary | Invariants to trace |
| --- | --- |
| CBA startup and settings | Follow component `config.cpp`, `XEH_preInit.sqf`, `XEH_postInit.sqf`, and `XEH_prep.sqf`. Check initialization order, persisted CBA setting names and defaults, and matching [player detail labels](../addons/recorder/stringtable.xml). |
| Recording lifecycle | Follow [start](../addons/recorder/fnc_startRecording.sqf), [registration](../addons/extension/fnc_newMission.sqf), and [callbacks](../addons/extension/fnc_handleCallback.sqf) into [capture](../addons/recorder/fnc_captureLoop.sqf). Check pause while waiting, late callbacks, duplicate starts, save limits, same-frame mission-script export, and [discard and restart](recording-lifecycle.md#save-limits-and-storage). |
| Client submissions | Follow [client bootstrap and sampling](../addons/recorder/fnc_installPlayerTrackingClients.sqf) to the server's `fnc_submit*.sqf` receivers. Track join-in-progress installation, `remoteExecutedOwner`, object ownership, curator assignment, and direct server calls where applicable. Check the listen host separately because it runs both server and client code. |
| Per-recording state | Follow [handler removal](../addons/recorder/fnc_removeCaptureHandlers.sqf), [reset](../addons/recorder/fnc_resetRecording.sqf), and [automatic restart](../addons/recorder/fnc_autoRestartMonitor.sqf). Check CBA per-frame handlers, event handlers, delayed callbacks, diff baselines, and reused entity IDs across two recordings in one mission. |
| Extension and playback | Follow [extension calls](../addons/extension/fnc_sendData.sqf) and [callback dispatch](../addons/extension/fnc_handleCallback.sqf). Check exact command names, argument slots and types, response and callback shapes, optional fields, and frame numbering at each boundary. For [player detail payloads](player-detail-tracking.md), trace the sampler, server baseline, emitted event, and playback consumer. Account for older peers explicitly where the [lifecycle protocol notes](recording-lifecycle.md#save-limits-and-storage) document them. |

Record which extension and web revisions you checked for changes that cross repositories. Review consequential changes with the [contract or recovery roles](agent-workflows.md).
