# Contributing

Help make travel documents easier to use without weakening their accuracy or exposing travelers' data.

## Start here

1. Open an issue for larger changes and describe the travel problem, rather than only a preferred implementation.
2. Fork the repository and make a focused branch.
3. Read the skill and its input-format reference before changing renderer behavior.
4. Use fictional data or synthetic fixtures. Never submit real booking files or valid ticket codes, even for a bug report.
5. On macOS, run `python3 tests/test_build.py` and render the example. Inspect affected pages at phone scale.
6. Open a pull request describing the behavior, validation and remaining limitations.

The included renderer requires macOS and Swift command-line tools. Python's standard library is enough for the test runner. No paid service or real booking is required.

## Changes that matter

- Keep source facts distinguishable from inferences and missing data.
- Preserve the exact ticket code, quiet zone and complete original fallback.
- Keep date, timezone, traveler, service, station and seat fields distinct.
- Do not shrink text to hide overflow. Keep links usable on a narrow screen.
- Keep dependencies and backend capabilities explicit. Document untested platforms honestly.
- Add regression coverage when changing behavior that could corrupt a code, lose a link, omit evidence or misidentify a traveler.

Good first contributions include improving the fictional demo, adding synthetic timezone/guest-name edge cases and clarifying confusing instructions. Larger work is listed in `docs/ROADMAP.md`.

## Pull-request checklist

- No private files, personal identifiers, credentials or valid ticket payloads are included.
- Relevant tests pass; visual checks and their limits are described.
- README and input-format documentation match the implementation.
- Existing source documents are not modified or silently deleted.

Please be respectful, describe reproducible problems, and discuss tradeoffs openly. Maintainers may ask for a smaller synthetic reproduction before investigating document-specific bugs.
