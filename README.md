# Mobile Travel Wallet

English · [简体中文](README.zh-CN.md)

Turn scattered bookings into one phone-friendly PDF: what time to leave, where to go, and what to show.

[![Three pages from the actual editorial PDF: home, journey overview and a timed day](docs/editorial-preview.png)](docs/Editorial_Travel_Wallet_Sample.pdf)

[Open the sample PDF](docs/Editorial_Travel_Wallet_Sample.pdf) · [Read the Skill](mobile-travel-wallet/SKILL.md)

## What it puts at your fingertips

- **Today’s plan:** large times, terminals, platforms, and the next action.
- **Tickets and stays:** original scannable codes when supplied, full booking evidence, and links to maps and hotel contacts.
- **Things to verify:** missing evidence and conflicting details stay clearly marked. The PDF is not a boarding pass or proof of entry authorization.

The sample is fictional and has no valid tickets. Your own wallet stays private.

## Use it

Install the [`mobile-travel-wallet`](mobile-travel-wallet/) folder in a client that supports Agent Skills. Give the agent your booking files or a folder it can read, then ask:

> Use `$mobile-travel-wallet` to make a phone-friendly PDF in English. Keep original ticket codes and flag anything I still need to verify.

Ask for any output language. The Skill delivers **one language per request** unless you ask for more. It can use Simplified or Traditional Chinese, English, Japanese, German, or custom language labels. Issuer originals always stay unchanged.

## Build the sample

On macOS with Swift command-line tools, from the repository root:

```sh
d=$(mktemp -d)
swift mobile-travel-wallet/scripts/build_editorial_pdf.swift \
  mobile-travel-wallet/assets/editorial-showcase.json \
  - "$d/wallet.pdf" "$d/qa"
open "$d/wallet.pdf"
```

A real build passes its evidence PDF instead of `-`. See the [input and rendering reference](mobile-travel-wallet/references/editorial-layout.md), [design and preview rules](mobile-travel-wallet/references/design-review.md), and [contribution guide](CONTRIBUTING.md). License: [MIT](LICENSE).
