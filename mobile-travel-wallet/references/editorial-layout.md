# Editorial PDF renderer

Start from the [approved page blueprint](editorial-blueprint.md) and the [language requirements](language.md).

Use `scripts/build_editorial_pdf.swift` on macOS for a complete reflow of the authored wallet pages. This is a separate generator from `build_mobile_pdf.swift` so the existing input format remains compatible. It never imports the old authored pages. Prepare a private JSON document and select original proof pages from a source PDF. Run:

```sh
swift scripts/build_editorial_pdf.swift private-wallet.json source.pdf wallet.pdf private-qa/
```

See `assets/editorial-example.json` for a synthetic three-page smoke test. Each card needs `id`, `label`, `title`, `subtitle` and `blocks`. Use one page for one job. Block roles are `row` (label, text, detail, optional target), `link` (text and target), `body`, `heading`, `note`, `notice`, `daygrid` (items of label and target) and `code` (target document ID; optional crop in source PDF point coordinates). For timed rows use card `role: "day"` and place HH:MM at the front of the label. Old specs also recognize a day card ID beginning with d. Use a clear date or status in each row, keep details brief, and split the card if the body-height check stops the build. Never reduce the type scale to force a page to fit.

Originals specify an ID, a 1-based page number in the source PDF, and a bookmark title. Use `locale`, optional `labels` for new languages, and `footerTargets` (three page IDs: home, tickets, proof). The legacy `footer` remains an explicit override. See the [English](../assets/editorial-locales/en.json), [Simplified Chinese](../assets/editorial-locales/zh-Hans.json) and [custom RTL](../assets/editorial-locales/ar.json) examples. Internal links have bookmarks as fallback. Static QR/Aztec regions are copied directly from the evidence and checked; no code is synthesized. Use separate original passes for dynamic or app-only codes. Successful digital checks do not imply physical reader acceptance.

The generator checks every authored page's content budget, links and bookmarks, preserves selected source pages and checks their text and rendered pixels. It produces contact sheets and a receipt for a final human visual review. Keep real input, QA images and output out of the repository. Review *every* page before delivery, especially dense day cards and mobile legibility.
