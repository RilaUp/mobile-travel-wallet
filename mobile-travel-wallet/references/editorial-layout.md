# Editorial PDF renderer

Start from the [approved page blueprint](editorial-blueprint.md) and the [language requirements](language.md).

Use `scripts/build_editorial_pdf.swift` on macOS for a complete reflow of the authored wallet pages. It never imports authored pages from a previous export. Prepare a private JSON document and select original proof pages from a source PDF. Run:

```sh
swift scripts/build_editorial_pdf.swift private-wallet.json source.pdf wallet.pdf private-qa/
```

See the [fictional example](../assets/editorial-showcase.json). Pass `-` instead of the source PDF only if `originals` is empty. Each card needs `id`, `label`, `title`, `subtitle` and `blocks`. Use one page for one job. Block roles are `row` (label, text, detail, optional target), `link` (text and target), `body`, `heading`, `note`, `notice`, `daygrid` (items of label and target) and `code` (target document ID; optional crop in source PDF point coordinates). For timed rows use card `role: "day"` and place HH:MM at the front of the label. Old specs also recognize a day card ID beginning with d. Use a clear date or status in each row, keep details brief, and split the card if the body-height check stops the build. Never reduce the type scale to force a page to fit.

Originals specify an ID, a 1-based page number in the source PDF, and a bookmark title. Use `locale`, optional `labels` for new languages, and `footerTargets` (three page IDs: home, tickets, proof). See [language and layout](language.md) for locale options. Internal links have bookmarks as fallback. Static QR/Aztec regions are copied directly from the evidence and checked; no code is synthesized. Use separate original passes for dynamic or app-only codes. Successful digital checks do not imply physical reader acceptance.

The generator checks every authored page's content budget, links and bookmarks, preserves selected source pages and checks their text and rendered pixels. It produces contact sheets and a receipt for a final human visual review. Keep real input, QA images and output out of the repository. Review *every* page before delivery, especially dense day cards and mobile legibility.

Crop coordinates are PDF points [x, y, width, height] from the source media box’s lower-left corner. Keep the full white quiet zone and original aspect ratio; visually verify the source page and any rotation before selecting a crop. Link the original and compare decoded output to the source (or compare the rendered pattern when decoding is unavailable).
