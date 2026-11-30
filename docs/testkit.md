# Local test cases

Run [HEMTT check and build](../CONTRIBUTING.md#running-checks) from the repository root. For in-game cases, follow the test-only compile setup, mission configuration, and RPT checks in the [regression README](../tests/README.md).

| Case | Existing check |
| --- | --- |
| Mission registration and save limits | [Save limits script](../tests/save_limits_regressions.sqf) exercises delayed and failed registration, pause and resume, save versus discard, and same-frame mission-script export. |
| Multiplayer submission ownership | [Recorder script](../tests/recorder_regressions.sqf) exercises rejected and accepted submissions for player snapshots, Zeus, and static weapons on dedicated and listen servers. |
| Client sampler state | The recorder script invokes the [client sampler subtest](../tests/client_sampler_regressions.sqf) to cover player-object and entity-ID changes, initial inventory, cache reset, and TFAR fallback. |
| Servicing and same-mission restart | The recorder script includes servicing thresholds, export reset, and stale callbacks. Use [dedicated-server lifecycle checks](recording-lifecycle.md#dedicated-server-verification) for extension and web outcomes. |

Use disposable missions and synthetic data. Keep test builds that disable the CBA compile cache out of release artifacts. The [regression README](../tests/README.md#test-build) documents final CBA functions that block parts of the recorder and client suites. Report what actually ran, any RPT errors, and which cases still need a working game setup. Restart the disposable mission after a suite that replaces recording state.
