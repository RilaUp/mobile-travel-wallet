# Roadmap

These are contribution opportunities, not promises or release dates.

## Available now

- Agent workflow for extraction, itinerary reconciliation and mobile PDF design.
- Native macOS renderer with readable cards, pagination, bookmarks and link actions.
- Original PDF page appendices and ticket-region preservation checks.
- Fictional demo and synthetic regression tests.

## Useful next steps

1. **Portable renderer:** support Windows/Linux with the same input format and preservation checks.
2. **Lossless image inputs:** support screenshots and image-based ticket originals without accidental resampling.
3. **Barcode payload comparison:** decode more symbologies and binary payloads while retaining pattern checks and keeping payloads private.
4. **Accessibility:** improve tagged PDF structure, reading order and large-text variants.
5. **Multilingual typography:** test CJK, accented names, right-to-left scripts and language-specific date presentation.
6. **Evidence ledger tooling:** add optional structured validation of hotel-night coverage, per-traveler names and timezone transitions. Avoid presenting absent evidence as a confirmed unbooked trip.
7. **Viewer checks:** document real iOS/Android viewer behavior for internal links, maps, calls and scan presentation.

Bring a concrete user scenario and a synthetic reproduction to the discussion. Prefer reliable small improvements over claims of automatic immigration readiness or universal ticket scanning.
