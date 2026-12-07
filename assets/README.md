# VietLineage Mobile visual assets

This folder contains the Mobile brand, fonts, heritage illustrations and optional
clan website decorations. Asset preparation does not change screen layouts.

- Web source: `dbao3175/VietLineage---FrontEnd`, commit
  `9bb65a5101bfa88aac91c7a76ce09d26b3c4bb32`, `public/assets/`.
- Mobile base before this pack: `576052704bc428122e73c71d8b83234e0c991961`.
- Copies match the committed Web source bytes, aspect ratio and transparency.
  SVG uses LF line endings on every platform through .gitattributes so inventory
  hashes also remain valid on Windows. The catalogue is a thumbnail overview
  only; use original files in the application.
- [Inventory and screen mapping](../docs/mobile-visual-assets.md).
- [Copy/paste implementation prompt](../docs/ai-prompts/mobile-web-assets.md).
- [Machine-readable inventory](web-assets-manifest.json) records source paths,
  SHA-256 hashes, dimensions, usage and exclusions.
- [Contact sheet](../docs/assets/mobile-web-asset-catalog.jpg).

## Main assets

| Path | Purpose |
| --- | --- |
| `brand/stitch-logo.png` | Primary VietLineage logo: the Web logo (`public/assets/stitch-logo.png`) with its baked-in grey checkerboard removed, centred on a cream rounded tile with transparent corners. The Android launcher icon, adaptive icon and splash are generated from this file at build time (`GenerateBrandResources` in `android/app/build.gradle.kts`). |
| `brand/logo.svg` | Secondary Web vector reference; do not replace the main logo. |
| `heritage/stitch-hero-temple.jpg` | Decorative temple banner; already on Mobile home. |
| `heritage/stitch-login-house.jpg` | Decorative login house image, ready for the login layout. |
| `heritage/stitch-family-memory.jpg` | Website preview illustration containing a family picture and UI; not a standalone portrait or restoration result. |
| `heritage/ceremony-01.jpg`, `ceremony-02.jpg`, `ceremony-03.jpg` | Web heritage/ceremony illustrations, not proof that a clan event occurred. |

`AppAssets.familyMemoryPhoto` continues to point to `ceremony-01.jpg` because
existing preview screens use it. The newly added website illustration has the
separate name `AppAssets.familyWebsitePreview`.

## Optional website themes

`website-themes/shared`, `rong-phuong`, `rong-may` and `co-trang` contain the
available original/AI decorations selected from the existing Web project.
Each source README is retained verbatim for attribution and context. These are
optional decorations for a future clan website surface, not mandatory images on
calendar, payment, forms, reports or empty API lists.

Five reconstructed dragon files described in the source `co-trang/README.md`
have unknown original provenance and are deliberately not included:
`song-long-trai.webp`, `song-long-phai.webp`, `long-phung.webp`,
`luong-long.webp`, `kim-long.webp`. The retained README describes the complete Web
theme. Mobile bundles the banyan engraving used by the app screens. The other
website-theme references remain in source.

Flutter decodes PNG/JPG/WebP with `Image.asset`. The brand SVG is a bundled reference;
there is currently no SVG renderer dependency. Do not pass an SVG to
`Image.asset` or add a dependency just to display the secondary logo.

## Fonts and licenses

The four Be Vietnam Pro weights (400, 500, 600, 700) were originally copied
byte-for-byte from Web commit `848586e2479b999704ec094445fc03029cfad945` and still
match the current source. See `fonts/OFL-BeVietnamPro.txt`, SIL Open Font License
1.1 (Google Fonts `ofl/bevietnampro/OFL.txt`, blob
`9e2c1177b1e7b9b2f63e122d37f8c21bc5dddc65`). No font modifications.

Optional Dancing Script is copied from Web with its source README and complete
`website-themes/fonts/OFL-DancingScript.txt` license, SIL OFL 1.1. The font remains in the reference assets outside the APK. Body text and inputs use Be Vietnam Pro. No runtime font-service request is needed.

## Data images

Actual clan/member avatars, clan covers, event media, albums, restoration inputs
and outputs, financial proof and payment QR must come from authorized APIs.
Local illustrations never substitute for a failed API, an empty album, a
successful payment, a bank identity or a completed AI restoration.
