# Approved v5 page blueprint

Use one job per authored page. If a trip is longer or a translation wraps, repeat a page type instead of compressing it. IDs and links come from the trip ledger and stay the same across languages.

| Page group | Required hierarchy |
|---|---|
| Home | Trip/date and title → city or route line → proof/tickets/stays → day index → pending actions. |
| Journey proof | Traveler's source name → 2–4 intercity leg summaries per page → stays / originals. Include actual arrival day on overnight legs. |
| Stays | Chronological booking stays, nights, named guests and evidence targets. Warn about unverified guest coverage. |
| One day | Date and trip portion → visually large times → location/terminal/seat when relevant → concise fallback or action → original evidence and contact links. Mark a target time separately from a booking. |
| Stay details | Documented address, check-in/out, named guest and contact; tappable map/call, linked verified source. |
| Before you leave | Unresolved proof, transfers, carrier instructions and conflicts; say what to check, not just what is missing. |
| Original index | Short link labels in document language; link to original pages. |
| Scan index and cards | One issuer code per page, clear event/service and time, full white quiet zone, one jump to the complete original. |
| Source appendix | Issuer layout, exact pages and language are sacrosanct; no style overlays. |

## Locked visual hierarchy

390 × 844 pt portrait with a 28 pt common left/right inset. Warm paper `#F8F4EB`, ink `#263A31`, pine `#315847`, single divider `#D8D3C5`, and one restrained soft notice `#E9EEE4` when useful. One quiet header and footer, labels aligned to the same leading edge. Use the renderer's shared blocks, not page-specific decoration.

- Page title 30 / 36 pt; prominent day time 22 / 27; row title 18 / 23. Main body 17 / 25, row notes 15 / 21, helper notes 14 / 20. Measured line heights and real content spacing stay consistent.
- One column, except the short day index. Give related rows a thin separator and deliberately space groups. Never put two adjacent competing outlines on normal content. Use code whitespace intentionally.
- Footer has localized Home / Tickets / Proof and stable internal destinations. Page number and bookmarks are fallback. Page links and cards must still work after reflow.
- Hard check body against the footer boundary. If a localized title, link or day is too long, adjust copy or split to a continuation page at full sizes, then rebuild every affected page.
