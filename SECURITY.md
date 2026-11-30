# Security and privacy

Do not post real booking confirmations, passports, boarding passes, personal addresses, valid barcodes or authentication tokens in issues or pull requests. Screenshots and PDFs can contain identifiers in visible text, annotations, metadata or encoded payloads.

Report ordinary renderer bugs with synthetic inputs. For a security vulnerability, use GitHub's private vulnerability reporting if it is enabled for this repository. If no private channel is available, open a minimal issue asking the maintainer for a private contact method without disclosing the exploit or sensitive files publicly.

The renderer accepts local PDFs referenced by the input JSON. Read inputs only from a trusted source, use current system PDF tools, and review external URL targets. It does not fetch bookings, submit tickets to airlines or make network requests. Clicking a map link contacts Google Maps; telephone actions depend on the device.

There is currently no formal support policy or guaranteed response time. This early release organizes booking evidence; it does not validate the legal sufficiency or authenticity of travel documents.
