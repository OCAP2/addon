# Recorder regression tests

## Test build

The suites replace addon functions with stubs. CBA compiles `PREP`ed functions
final, so a release build cannot run them: `save_limits_regressions.sqf` stops
with an error, and the stubs of the others fail. Build a test copy with
`#define DISABLE_COMPILE_CACHE` above the CBA include in
`addons/main/script_macros.hpp`, which makes `PREP` use plain `compile`, then
`hemtt build`. Never ship that build.

`recorder_regressions.sqf` and `client_sampler_regressions.sqf` also stub CBA's
own functions (`CBA_fnc_addPerFrameHandler`, `CBA_fnc_waitUntilAndExecute`),
which stay final in any CBA build. Their servicing and client sampler parts
therefore fail with "Attempt to override final function", on `main` as well;
the server-side submission checks run.

## Suites

`marker_type_regressions.sqf` checks startup and scripted markers, including
creation at the reveal frame when an excluded marker changes to an allowed type.
It checks creator and side after the original unit is removed, and verifies that
a recording reset clears owner IDs for markers that are still hidden. It also
checks updates, deletions, and direct submissions of excluded types. Use a fresh
CBA-only multiplayer mission with the OCAP test build on the server and add the
following to the mission's `cba_settings.sqf`.

```sqf
force OCAP_settings_autoStart = false;
force OCAP_settings_excludeMarkerTypeFromRecord = "['Empty']";
```

Set `cba_settings_hasSettingsFile = 1;` in `description.ext` if the mission was
saved without CBA.

Copy the script into the mission's `tests/` folder and run on the server after
briefing. The default origin is the dedicated server or listen host.

```sqf
[] execVM "tests\marker_type_regressions.sqf";
```

For a remote-origin run, start a fresh mission and have a client join in progress.
Pass the client's network owner, for example `owner testClient` for a named
playable unit. If the mission restricts `CfgRemoteExec`, allow `call` for this
disposable test. The server RPT should end with `[OCAP marker types] ALL TESTS
PASSED`. The script intercepts extension writes and consumes the initial marker
scan. Restart the mission after the run.

`recorder_regressions.sqf` and `client_sampler_regressions.sqf` exercise the
installed addon's actual submission functions, sampling callbacks, export reset
and restart entry point. They require Arma multiplayer; HEMTT checks/builds do not
execute them.

Use a **disposable** CBA-only test mission with OCAP on the server only, auto-start
disabled, and two connected players with different network owners. Give one player
an assigned Zeus curator. Name the non-curator player `testClient` and the curator
player `testCurator` in the editor. Copy the scripts into the mission's `tests/`
folder and execute on the server:

```sqf
[testClient, testCurator] execVM "tests\recorder_regressions.sqf";
```

Run once on a dedicated server and once on a listen server with `testClient` as
the host. Allow `call` and the five tested submission endpoints in the test
mission's `CfgRemoteExec`; the synchronization barrier also uses `call`.

The RPT must end with `[OCAP regression] ALL TESTS PASSED`, with no script errors.
The suite checks that a real remote client cannot overwrite another player's
medical diff baseline, impersonate a curator, or submit Zeus reports without
curator assignment. Static-weapon assembly/disassembly spoofing must leave no
claim or dedupe state. Positive controls cover legitimate static-weapon owners,
direct server AI calls, snapshot ownership and curator submissions.

The client subtest uses the actual installed sampler callback from CBA's timed
PFH registry (`CBA_common_PFHhandles` / `CBA_common_perFrameHandlerArray`). It
switches control between identical-kit units, checks independent object and
entity-id changes, and verifies that all caches and radio readiness are reset.
With death snapshots disabled and the inventory interval still at 120 seconds,
each new id must immediately receive a full initial inventory on its next turn;
an unchanged unit must not resend early. The server checks the accepted snapshot
baselines and emitted full payloads. The client restores the original player and
sampler afterwards.

The same client subtest exercises the installed TFAR LR-code helper with mocked
TFAR APIs and an active `[radioObject, qualifier]` tuple. An empty live code with
codes enabled must query the object's `tf_encryptionCode` and resolve the side
variable. It checks the complete tuple reaches the live-code API, only the object
reaches the property API, and empty side codes, non-empty live codes and globally
disabled codes remain safe. TFAR is not required; mocks are restored afterwards.

The suite also samples 100 successive fuel/damage improvements of `0.005`,
checks idle closure and whole-session noise suppression, then exports and restarts
with different static membership and reused vehicle ids. Pending disassembly
claims, dedupe state and an assembly callback from the old recording must not
produce events in the new one.

Extension writes are intercepted, and the servicing clock is advanced only in an
unscheduled block. The suite replaces recording state and removes the servicing
PFH; restart the mission afterwards. It is an opt-in test artifact, not included
in the release PBOs.

`save_limits_regressions.sqf` checks the save limits: a recording registers the
mission with the extension once, when it starts, and begins the capture and
announces it only once the extension confirms it, however long that takes; a
failed start ends the recording; a mission that ends while it registers is
discarded; a pause while it registers holds the capture back until recording
resumes, and a registered mission never captured is discarded at mission end;
a mission that ends before `minMissionTime` is discarded
(`:MISSION:DISCARD:`) unless a mission script exports it on the same frame; a
longer one is saved; `saveMissionEnded` disabled does neither. It needs no
players and takes about a minute. Execute it on the server once the extension
storage is initialized, with auto-start disabled:

```sqf
execVM "tests\save_limits_regressions.sqf";
```

The RPT must end with `[OCAP save limits] ALL TESTS PASSED`.

Lifecycle commands to the extension are intercepted, so nothing is registered
or saved. The suite replaces recording state and resets per-unit recording
variables, and a recording start it simulates also satisfies the auto-start
waiter; restart the mission afterwards. It is an opt-in test artifact, not
included in the release PBOs.

`admin_ui_regressions.sqf` checks that the Administrator UI setting
(`OCAP_enabledAdministratorUI`) only shows or hides the diary entry. A player in
the administrator list raises `OCAP_setFocusStart` from their own machine and is
accepted with the UI disabled, after turning it on and after turning it off
again, while the entry appears and disappears on their client. The setting is
changed through `CBA_settings_fnc_set` (source "server"), so its change handler
is what applies it, and turning it on and off in the same frame must leave no
entry behind. Once out of the
list (and logged out), they are rejected with the UI off and on, and turning the
UI on gives them neither the entry nor `OCAP_hasAdminControls`. A server-local call is always
accepted. Execute it on the server with one connected player who is not logged
in as admin and not the listen host:

```sqf
[testClient] execVM "tests\admin_ui_regressions.sqf";
```

The client raises the event with `remoteExecCall` to `CBA_fnc_localEvent`, so
allow `CBA_fnc_localEvent` and `call` in the test mission's `CfgRemoteExec`. The
event's work (`OCAP_recorder_fnc_setFocusStart`) is stubbed, so it needs the test
build and no recording. The RPT must end with
`[OCAP admin UI] ALL TESTS PASSED`; the suite restores the list, the setting
and the client's entry afterwards.

`chat_redaction_regressions.sqf` checks that a `#login` chat command reaches the
extension with everything after `#login` masked, in any case and behind any
Unicode whitespace, a non-breaking space included, while ordinary chat and
`#login` inside a sentence are recorded as typed. It needs no
players and runs in a moment. Execute it on the server of the test build:

```sqf
execVM "tests\chat_redaction_regressions.sqf";
```

The RPT must end with `[OCAP chat redaction] ALL TESTS PASSED`. Extension writes
are intercepted and restored afterwards.
