# Design review and preview contract

The public preview is a product deliverable: it must look like the wallet people actually receive. The [editorial page blueprint](editorial-blueprint.md) is the source of truth for paper, ink, type scale, spacing, dividers, link styles, and page jobs. Apply it to every authored page, not only the cover. Do not version a new cover separately from old body pages. Issuer originals keep their own layout.

## Before handing off a real wallet

- Compare the cover, journey overview, busiest day and scan page side by side. Titles, the leading edge and footer must align across pages. Scan each page at phone size: the next time, place or action should read first. Use whitespace and one separator rather than multiple outlines.
- Check long words and translated strings for collisions; reflow or split the page without shrinking type. On the ticket page, respect the quiet zone and keep the link to the original next to the code.
- Inspect every page, including source appendix, at the size it is expected to be used. Re-run the content, destination, link and barcode checks from the renderer. Do not claim on-site validation from this review.
- Optional local reviewers: use Refero for reference selection, Interface Details for typography and alignment, and Impeccable for rendered visual critique. These checks also work without those optional tools; do not package third-party skills or require unrelated downloads.

## Update the public README preview

1. Use the fictional fixture shipped with the skill. Never use a real trip PDF, booking details, private deep links, valid codes, or a screenshot from a traveler's device.
2. Render with the **same editorial PDF renderer** as the actual wallet, then show full, unaltered PDF pages. Use the cover, overview, and a timed day. Keep page width, gutters, and captions consistent. Do not hide dense sections or create a prettier mockup that the renderer cannot reproduce.
3. Open the PNG at GitHub reading width and check it alongside the linked PDF. Both must come from the same run. Replace both assets when the default wallet rendering changes. Keep the image alt text and sample link accurate.

From the repository root on macOS, render into a temporary folder; after visually checking the results, update the two editorial sample assets in `docs/`:

```sh
d=$(mktemp -d)
swift mobile-travel-wallet/scripts/build_editorial_pdf.swift \
  mobile-travel-wallet/assets/editorial-showcase.json \
  docs/Example_Travel_Wallet.pdf "$d/Editorial_Travel_Wallet_Sample.pdf" "$d/qa"
swift mobile-travel-wallet/scripts/render_editorial_preview.swift \
  "$d/Editorial_Travel_Wallet_Sample.pdf" "$d/editorial-preview.png"
```

The older public example is a synthetic seed only; this fixture includes no issuer page or code. The generated PDF and PNG are both safe for a public repository only when produced with the shipped fictional fixture.
