# Renderer input format

Create UTF-8 JSON privately. All source paths resolve relative to the JSON file (absolute paths also work). Do not put real inputs into the skill repository. Unknown or unsupported fields are not a substitute for reading sources.

Top-level fields:

- `title`: PDF metadata title.
- `pages`: nonempty list of `{id, eyebrow, title, blocks}`. IDs are unique across pages and originals; first page is Home.
- `navigation`: up to three `{label,target}` internal navigation buttons. Targets must exist. Defaults to Home only.
- `originals`: optional list of `{id,path,page,title}`; `page` is 1-based. Each selected source page is appended unchanged in content; select English source pages if available. PDFs only.

Block types:

| `type` | Required fields | Use |
|---|---|---|
| `text` | `text` | Main readable body text |
| `note` | `text` | Small contextual detail |
| `heading` | `text` | Section title |
| `field` | `label`, `value` | Source facts; use explicit missing-value wording |
| `link` | `text`, exactly one of `target` or `url` | Internal page or external HTTPS/telephone action |
| `code` | `original_id`, `crop` | Original vector ticket region; linked full-source fallback is added |

For map links, use `https://www.google.com/maps/search/?api=1&query=` plus a properly encoded exact address or terminal/station name. For calls use `tel:+` and country code/digits only. External links support HTTPS and international `tel:+` numbers, never executable/local URLs. The renderer validates syntax; an agent must verify the actual destination/address against the source.

`crop` is `[x,y,width,height]` in bottom-left PDF media-box coordinates, must lie within the source page and include the code's quiet zone. The dedicated code page should contain only a short traveler/service identity, code, essential reference and source fallback. Long blocks are split across continuation pages; use shorter cards for easier navigation.

Example: `assets/example.json` contains fictional names and places. Tests create a synthetic non-ticket pattern in a temporary PDF to verify code copying without distributing valid travel credentials.
