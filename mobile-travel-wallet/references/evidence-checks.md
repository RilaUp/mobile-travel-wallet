# Evidence checks

Use a private ledger with these columns: event/date, local timezone, traveler(s), type, origin/destination or property, exact stated details, booking status, source file/page, conflict/action.

| Check | Required behavior |
|---|---|
| Hotel nights | Treat stays as check-in inclusive/check-out exclusive. Check each night per traveler; an overnight flight may explain no hotel. |
| Shared accommodation | Compare all travelers with named guests and maximum occupancy. A double room does not establish permission for another guest. |
| Airports | Match airport codes AND terminals. Do not route a traveler to their previous arrival airport when departure differs. |
| Service and platforms | Preserve operator, flight/train number and station name. Label platforms as ticket-stated and subject to change. |
| Seats | Distinguish seat/coach number from class, platform, ticket and reservation reference. An empty reservation field does not prove no separately purchased seat exists. |
| Dates and zones | Display local dates at both ends. Validate timezone arithmetic when deriving a next-day arrival. Mark inferred dates instead of asserting they were printed. |
| Transfers | Check airport/hotel/station legs. No ticket supplied may be normal for taxis or contactless transit; do not call it unbooked. |
| Booking state | Separate ticketed flights from unissued reservations, visa-only vouchers, canceled records and older versions. Only claim the status shown. |
| Payment | Distinguish prepaid, company-paid, pay at property and unknown. Do not infer payment from presence of a voucher. |
| Baggage | Preserve exact allowance notation; `1PC` alone does not establish weight or cabin baggage rules. |
| Check-in windows | Flag late arrivals and early departures without inventing latest check-in deadlines or transfer durations. |
| Codes | Identify traveler, service/date, file/page, crop bounds, quiet zone, symbology if known and complete-original fallback. |
| Conflicts | Show both source values when unresolved; do not silently choose the more convenient time/name. |

Avoid collecting passport details unless requested or essential to a specific document. Keep booking evidence available privately, but do not interpret it as proof of visa eligibility or a guarantee of entry. Verify live airline, railway or official border requirements separately if the user asks; cite official sources with a checked date. Otherwise label the document as a booking snapshot, not a live travel-status service.
