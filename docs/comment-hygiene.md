# Comment hygiene

Keep the reasons that a future edit could miss. Preserve public Natural Docs topics, documented examples, and setting help. Check the [documentation workflow](../.github/workflows/docs.yml) when editing generated documentation inputs.

- Explain locality and scheduler constraints near the affected handler. Keep the reason for ordering across registration, first capture, final capture, export, and discard.
- Document positional extension arguments, payload defaults, and public CBA names at the boundary that owns them. Put longer history and operational evidence in [Maintainer context](maintainer-context.md) or the relevant runtime guide.
- Preserve `#include`, `#define`, conditional preprocessing, macro continuation lines, and HEMTT suppressions. Check token boundaries when moving inline comments in macros and configuration.

Keep comment-only diffs focused and review the SQF and config around every changed block. Use [HEMTT check](../CONTRIBUTING.md#running-checks) when comments touch preprocessing or build inputs.
