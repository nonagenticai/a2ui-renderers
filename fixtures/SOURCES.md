# Fixture sources

Every fixture in this directory is a byte-for-byte copy of a committed artefact
the live site serves. The hash is the value in the artefact itself; it is
recorded here so a host's test can prove which surface it rendered.

| Fixture | Source | SHA-256 |
|---|---|---|
| `book-editions.json` | `nonagenticai/nonagentic_homepage` → `assets/a2ui/en/book-editions.json` | `715e0a69c7ad305519f6e2c2ff77be7dcb907c873ba48f75f3697c56361ff822` |
| `home-hero.json` | same → `assets/a2ui/en/home-hero.json` | `48065a5db783bd9a89a100497b6e1db840e52ab390f854eba429794a1eb86f91` |
| `applications.json` | same → `assets/a2ui/en/applications.json` | `d2f4fc7f2595d26498227017ab391d95c87cb38e63374eb6a4d27643ac253a7c` |
| `element-gallery.json` | same → `assets/a2ui/en/element-gallery.json` | `752e20d1d16be90266839c7c81a664f86db7bc77a611a0af016714d931078e68` |
| `element-specs.json` | `nonagenticai/chat-bridge` → `tests/fixtures/elements/sections.json` | `a326954d06d60926819a141c2caeb05b6ed0faa94ff3dd267c17d46a9e7de262` |
| `element-signatures.json` | same → `docs/elements/signatures.json` | `37209092815845e8f914a055720c6514d1c148cea34cfb87a1d09b059c458f97` |

Copied 2026-12-10 from the site repository at the tip of `main` after the
`a2ui-agent-sdk==0.14.1` regeneration (all 220 artefacts byte-identical).
`applications.json` and `element-gallery.json` were refreshed 2026-12-14 from
the site's 36-family gallery: features now carry their icon as a Column
extension (a visible Icon leaf in parity), and the gallery adds the newsletter
band. Every fixture hash in this table is the artifact the site serves.

The surfaces use the A2UI 1.0 Basic Catalog
(`https://a2ui.org/specification/v1_0/catalogs/basic/catalog.json`) and the
site's presentation extension at `component["@metadata"].extensions.html`
(tag/class/id/href/icon/webp). A host that ignores the extension still receives
a valid Text/Column/Row/Card/Image/Button/List tree.

To refresh a fixture: copy it from the site repository, recompute the hash with
`sha256sum`, and update this table in the same commit. A test that fails after a
fixture update is telling you an SDK regressed or the fixture changed shape —
read the diff before editing the assertion.

## The element contract (`element-specs.json` + `element-signatures.json`)

These two files have a job the rendered fixtures do not: they are the contract
two runtimes are graded against, from two repositories that cannot read each
other in CI.

- `element-specs.json` — 36 `PageSpec` pages, one per section family; the
  content both runtimes must compile.
- `element-signatures.json` — for each family, the user-visible leaves (text,
  links, buttons, images, icons) in paint order. Component ids and grouping
  wrappers are deliberately absent: the macro side and the bridge runtime are
  allowed to build the tree from different intermediate Columns.

`nonagenticai/nonagentic_homepage` regenerates the signatures from its Python
macros (`make a2ui-elements`), and `nonagenticai/chat-bridge` compiles the same
specs through `src/site/compile.ts`. Each repository's CI checks its own half
against these files, and both are private, so this public copy is the only
shared truth — no token, no cross-repo checkout.

`bun scripts/check-corpus.mjs` (and the `corpus` job in `web.yml`) proves the
corpus is intact: the families match in both directions, every signature is a
non-empty list of known leaves, and both hashes match the table above.
