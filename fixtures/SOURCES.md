# Fixture sources

Every fixture in this directory is a byte-for-byte copy of a committed artefact
the live site serves. The hash is the value in the artefact itself; it is
recorded here so a host's test can prove which surface it rendered.

| Fixture | Source | SHA-256 |
|---|---|---|
| `book-editions.json` | `nonagenticai/nonagentic_homepage` → `assets/a2ui/en/book-editions.json` | `715e0a69c7ad305519f6e2c2ff77be7dcb907c873ba48f75f3697c56361ff822` |
| `home-hero.json` | same → `assets/a2ui/en/home-hero.json` | `48065a5db783bd9a89a100497b6e1db840e52ab390f854eba429794a1eb86f91` |
| `applications.json` | same → `assets/a2ui/en/applications.json` | `1b3e8a64bfe8f35647d31c9570d0e40e99a28bcffc38b4677b6db123e9495a30` |
| `element-gallery.json` | same → `assets/a2ui/en/element-gallery.json` | `9caacceeb84c7326bef4380e3e8b3a4cc7b745e42c5f87220bc80bad9471e8ea` |

Copied 2026-12-10 from the site repository at the tip of `main` after the
`a2ui-agent-sdk==0.14.0` regeneration (all 220 artefacts byte-identical).
`element-gallery.json` was copied 2026-12-11 from `nonagentic_homepage` commit
`80f219a` (`lane/live-canvas`, before its merge) and is the first fixture that
exercises the table, callout and chart compositions.

The surfaces use the A2UI 1.0 Basic Catalog
(`https://a2ui.org/specification/v1_0/catalogs/basic/catalog.json`) and the
site's presentation extension at `component["@metadata"].extensions.html`
(tag/class/id/href/icon/webp). A host that ignores the extension still receives
a valid Text/Column/Row/Card/Image/Button/List tree.

To refresh a fixture: copy it from the site repository, recompute the hash with
`sha256sum`, and update this table in the same commit. A test that fails after a
fixture update is telling you an SDK regressed or the fixture changed shape —
read the diff before editing the assertion.
