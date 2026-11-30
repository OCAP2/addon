# Contributing

- [Maintainer context](docs/maintainer-context.md) maps addon boundaries and their consumers.
- [Comment hygiene](docs/comment-hygiene.md) covers SQF comments, configuration, and preprocessor directives.
- [Agent roles and handoffs](docs/agent-workflows.md) describes source navigation and verification evidence.
- [Local test cases](docs/testkit.md) maps changes to HEMTT checks and SQF regressions.

## SQF and CBA

Follow the nearby code and [.editorconfig](.editorconfig). Use each component's `script_component.hpp` and existing `FUNC`, `EFUNC`, `GVAR`, and `EGVAR` macros. Register prepared functions in the component's `XEH_prep.sqf` and check its [CBA and PBO configuration](addons/recorder/config.cpp). Trace the machine and scheduler context wherever a function can be reached from both a local call and a remote event.

Keep public CBA event and setting names, defaults, ranges, and value types compatible with existing missions. Use the existing [stringtable](addons/recorder/stringtable.xml) for localized player detail labels and tooltips, and check the matching [CBA registrations](addons/recorder/XEH_preInit.sqf). Preserve feature detection and vanilla fallbacks for optional mods such as ACE3 and TFAR.

## Running checks

Run the same HEMTT commands as [build CI](.github/workflows/build.yml) from the repository root.

```sh
hemtt check
hemtt build
```

`hemtt build` writes testable PBOs under `.hemttout/build/`. Use `hemtt release` for release packaging checks when needed. See the [release workflow](.github/workflows/release.yml) and [build instructions](README.md#building-from-source).

HEMTT verifies static and build behavior. For runtime changes, select a [local case](docs/testkit.md) and follow the [regression setup](tests/README.md) in a disposable Arma 3 mission. Aim to exercise every changed success and failure path and report the cases, topology, RPT results, and remaining gaps. HEMTT does not execute the SQF regression scripts or measure their coverage.
