<div align="center">

# Mobile Travel Wallet

### Your trip. Your tickets. One phone-friendly PDF.

Turn scattered booking confirmations into a travel companion you can actually use at the airport, railway station, hotel reception, or border desk.

[Get started](#get-started) · [Preview](#see-the-output) · [How it works](#how-it-works) · [Contribute](CONTRIBUTING.md)

![Status: early release](https://img.shields.io/badge/status-early_release-276653)
![License: MIT](https://img.shields.io/badge/license-MIT-blue)
![Renderer: macOS](https://img.shields.io/badge/renderer-macOS-black)

</div>

## The problem

You have booked the trip. The information is still spread across airline emails, railway tickets, hotel vouchers and screenshots.

At the station, you need the platform and ticket code. At the hotel, you need the address and booking reference. At a border desk, you may need to show where you are staying and how you will leave. Finding each detail should not mean searching through a dozen attachments on a small screen.

**Mobile Travel Wallet turns those documents into an organized, linked PDF with the original evidence close at hand.**

## What you get

| In the moment | What the wallet gives you |
|---|---|
| “Where am I going today?” | A daily card with large times, full dates, routes and accommodation. |
| “Which airport, station or platform?” | Exact names, airport codes, terminals and ticket-stated platforms; coach and seat when supplied. |
| “I need my ticket now.” | A dedicated page with the original ticket code and a link to the complete original ticket. |
| “How do I find the hotel?” | A tappable Google Maps link using the supplied address. |
| “I need to call reception.” | A tappable international phone number. |
| “Can I show my bookings?” | A travel/accommodation overview and the original supporting pages. |
| “Did I forget anything?” | Checks for uncovered nights, conflicting dates, guest-name mismatches, missing documents and undocumented transfers. |

Works for solo trips, couples, family travel and work trips. The same daily-card format can be used for events and appointments.

## See the output

[![Three real editorial PDF pages from the fictional sample: home, journey overview, and a timed day](docs/editorial-preview.png)](docs/Editorial_Travel_Wallet_Sample.pdf)

[Open the fictional editorial PDF](docs/Editorial_Travel_Wallet_Sample.pdf) to try its bookmarks and links.

The image above is exported from the same renderer and same fictional PDF linked here. It is not a mock-up, and contains no real bookings or usable ticket codes. See the [design and preview rules](mobile-travel-wallet/references/design-review.md) for the reproduction commands.

## Why this approach

- **Designed for the phone.** One column, readable text, large action buttons and continuation pages instead of dense spreadsheet tables.
- **Evidence stays connected.** Summaries link to original booking pages. Missing fields stay missing rather than being guessed.
- **Ticket codes stay original.** Copy the source region; do not generate a new QR code from a booking number. The renderer compares the copied pattern with the source before completing the PDF.
- **Useful without a new account.** The resulting PDF can be kept on the traveler's phone. Original evidence remains available offline; external maps and calls depend on connectivity and device support.
- **Reusable beyond one itinerary.** No fixed traveler, destination, trip length or booking provider. Adapt the workflow and layout to the documents you have.
- **Open to improvement.** The skill, renderer, input format and synthetic tests are included under the MIT license.

## Get started

### 1. Get the project

```bash
git clone https://github.com/RilaUp/mobile-travel-wallet.git
cd mobile-travel-wallet
```

### 2. Use it with your agent

Install the **inner `mobile-travel-wallet` folder** using your agent's documented skill-installation method. It contains `SKILL.md`, agent metadata, references, an example input and the renderer. Installation locations differ between agent clients.

You can also ask an agent with local file access to read `mobile-travel-wallet/SKILL.md` directly, then give it your booking folder or attachments:

> Use the Mobile Travel Wallet skill to turn these flight, train and hotel documents into an English PDF for my phone. Include each day's schedule, clickable maps and hotel phone numbers, seats and platforms when supplied, original ticket codes, and a booking-evidence section. Check for missing or conflicting information. Do not invent anything.

After installing it in a client that supports `$` skill invocation:

```text
Use $mobile-travel-wallet with my booking documents.
Create a phone-friendly PDF with daily plans, original ticket codes,
map and call links, original confirmations, and unresolved booking issues.
```

**You provide documents; the agent prepares the structured input. You do not need to write JSON yourself.**

The default editorial wallet uses the same spacious page system throughout. Run it in the user’s language: English, Simplified or Traditional Chinese, Japanese and German have built-in navigation labels. Other languages use custom labels and optional right-to-left page layout. The skill delivers one language edition by default and makes extra editions only when requested. Original issuer pages stay unchanged. See the [page blueprint](mobile-travel-wallet/references/editorial-blueprint.md) and [localization guide](mobile-travel-wallet/references/language.md).

### 3. Try the renderer without personal documents

On macOS with Swift command-line tools, render the current fictional example:

```bash
d=$(mktemp -d)
swift mobile-travel-wallet/scripts/build_editorial_pdf.swift \
  mobile-travel-wallet/assets/editorial-showcase.json \
  docs/Example_Travel_Wallet.pdf "$d/Editorial_Travel_Wallet_Sample.pdf" "$d/qa"
```

The renderer refuses to overwrite an existing file. See the [preview contract](mobile-travel-wallet/references/design-review.md) to render the matching README image. The original renderer and older fixture remain available for legacy inputs.

## How it works

```mermaid
flowchart TD
    A["Booking PDFs, images and vouchers"] --> B["Agent extracts and reconciles evidence"]
    B --> C["Renderer creates linked mobile PDF"]
    C --> D["Check pages, links and original codes"]
```

The **agent skill** handles reading documents, checking evidence, organizing daily information and identifying gaps. The **bundled renderer** turns the prepared JSON into the PDF, preserves selected original pages, adds bookmarks and links, paginates long content and checks copied code regions.

This is a skill package with executable tooling, not an automatic booking-import service. The renderer alone does not extract information from attachments or check airline systems.

## What's inside

| Component | Purpose |
|---|---|
| [`SKILL.md`](mobile-travel-wallet/SKILL.md) | The reusable extraction, reconciliation, document-design and verification workflow. |
| [`agents/openai.yaml`](mobile-travel-wallet/agents/openai.yaml) | Skill display metadata and a starter prompt. |
| [`scripts/build_mobile_pdf.swift`](mobile-travel-wallet/scripts/build_mobile_pdf.swift) | The native PDF renderer. |
| [`references/`](mobile-travel-wallet/references/) | Evidence checks, input format, rendering requirements and code handling. |
| [`assets/example.json`](mobile-travel-wallet/assets/example.json) | A fictional input you can run immediately. |
| [`tests/test_build.py`](tests/test_build.py) | Synthetic regression tests without personal tickets. |

## Compatibility and current limits

| Area | Current behavior |
|---|---|
| Bundled renderer | macOS, Swift and Apple's PDFKit/AppKit. No Python PDF packages required. |
| Windows / Linux | The workflow can be followed with other PDF tools; a portable scripted renderer is not bundled yet. |
| Inputs | Agent-readable booking documents; PDF renderer sources must be PDFs. Images/screenshots need extraction or conversion with available tools. |
| Ticket codes | Preserve an original PDF region with its quiet zone. Rotated source pages require deliberate preprocessing. |
| Language | English by default; follow the traveler's preference. Original evidence keeps its original language. |
| Booking status | A snapshot of supplied evidence, not live airline, railway or hotel status. |
| Scan verification | Pattern comparison checks faithful copying. It does not prove live scanning, ticket validity or carrier acceptance. |
| PDF actions | Map, phone and internal navigation support varies by viewer/device. Bookmarks and printed page numbers are also included. |

The wallet helps present booking evidence. It does not replace a boarding pass, visa or required official document, and does not guarantee border admission.

## Privacy comes first

Keep real bookings, passport details, booking references, valid ticket codes and generated private wallets **outside this repository**. Process documents in an environment you trust; an agent provider may receive files you supply to it.

The repository ignores common travel-document and image formats. Only the explicitly allowlisted fictional demo is tracked. Do not upload the original private PDF from which you derived a workflow or a bug report. The renderer itself makes no network requests, but opening an external map link sends the location query to Google Maps.

See [SECURITY.md](SECURITY.md) for safe reporting.

## Development and validation

```bash
python3 tests/test_build.py
```

The tests exercise actual PDF generation, long-content pagination, internal/external links, original-page attachment, code-pattern preservation, output overwrite protection, and rejection of invalid paths/pages/crops/links. GitHub Actions runs the suite on macOS when enabled for this repository.

Visual inspection remains required: automated tests do not establish that every real-world document is correctly extracted or readable on every phone.

## Help shape the project

Useful contributions include a portable renderer, lossless image-based tickets, stronger payload decoding, accessible/tagged PDFs, multilingual typography and more synthetic edge cases. See the [roadmap](docs/ROADMAP.md) and [contribution guide](CONTRIBUTING.md).

Found a problem? [Open a bug report](https://github.com/RilaUp/mobile-travel-wallet/issues/new?template=bug_report.yml). Have an idea? [Suggest an improvement](https://github.com/RilaUp/mobile-travel-wallet/issues/new?template=feature_request.yml).

If this helps you travel with less document hunting, a star helps other travelers and contributors find the project.

## License

[MIT](LICENSE). You can use, modify and redistribute the skill and code under that license. Third-party booking documents, ticket codes, logos and traveler information are not covered by this project's license.
