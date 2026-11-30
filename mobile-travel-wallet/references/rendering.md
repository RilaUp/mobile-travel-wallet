# Rendering and verification

## Backend

The bundled renderer uses Swift, AppKit, CoreGraphics and PDFKit, available on macOS with Swift command-line tools. It requires no downloaded Python packages. Run it with input JSON and output PDF paths. It refuses to replace an existing output; choose a new path or deliberately remove an output known to be yours. Keep cache and temporary renders in a writable private folder.

For other platforms, implement the same input structure with available PDF tools; use ReportLab/PyMuPDF when present. This fallback requires actual rendering and checks, not merely an HTML file renamed `.pdf`.

## Original codes

Crop coordinates are PDF points `[x, y, width, height]`, measured from the bottom-left of the source media box, not screenshot pixels. Render the original page, identify the barcode and convert coordinates carefully. Include white space around all four sides. Do not assume a barcode's position from another ticket.

Use `original_id` to bind a code to a declared original. The source file, page and original ID must resolve to the same ticket. The renderer copies that region without rebuilding the payload, appends the complete original page and compares thresholded source/output renders at 900 × 900 pixels. It fails if more than 0.1% of pixels differ. This checks faithful copying, not scan acceptance or ticket validity. Visually inspect the output code at phone scale even after this check. Preserve original aspect ratio; non-square barcodes are supported.

Rotated source pages require a deliberate preprocessing/coordinate conversion step; the bundled code crop rejects nonzero page rotation. Do not silently guess. Raster screenshots can be embedded through an available PDF/image tool before using the native renderer; retain the original lossless file and inspect its readability. Never use generative image editing for ticket codes.

## Release checks

- Review every generated page for overflow and every selected appendix page for legibility.
- Check every source-derived fact in daily cards against its exact document/page.
- Check internal link targets, URL encoding, `tel:` values and bookmarks. Confirm at least representative map/call links in a compatible viewer when available; do not claim device testing that did not happen.
- Confirm all codes match their traveler, route/date and complete original. Distinguish payload decoding from a faithful-render check.
- If text extraction order changes when appending a PDF, verify important field values and page renders; extraction order alone does not prove lost visual content.
- Inspect at approximately a 390-pixel-wide screen, rather than only on a desktop zoomed view. Keep text selectable and preserve original vector content.
- Confirm date range includes any next-day return arrival. Keep all generated pages in the user's selected language; source evidence retains its original language.
- Report unresolved guest-name mismatches, missing boarding passes/seats and undocumented transfers without asserting they are unbooked.
