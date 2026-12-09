# Press asset guide

The press kit uses [the asset configuration](_data/press_kit.yml) as its inventory. Add entries when files are ready to distribute. Use descriptive archive names and provide titles and preview alt text in English and Brazilian Portuguese. See [the build and publishing instructions](README.md) for the configuration fields.

## Images

| Category | Recommended export | Source location |
| --- | --- | --- |
| Screenshots | Original PNG, 1920 × 1080 or larger when available | `assets/img/screenshots/` |
| Logos | SVG or transparent PNG, preferably at least 2000 px wide | `assets/img/press/logos/` |
| Key art | Original PNG. Aim for 3840 × 2160 for landscape, 1080 × 1920 for portrait, or 1080 × 1080 for square | `assets/img/press/key-art/` |
| Store and library artwork | Original PNG at the dimensions required by the storefront | [Shared artwork repository](README.md#use-the-shared-steam-artwork) |

Keep original resolutions for screenshots and storefront artwork. For oversized logo exports, use an optimized PNG that retains transparency and sharp edges. The build creates smaller previews for PNG logos. Set `light_preview: true` for artwork that needs a light preview background. Add only files cleared for public distribution.

Set `brand: studio` on studio logos so they appear in the studio section. Game logos, key art, and storefront artwork appear in the game section by default.

## Video

Use MP4 with H.264. Export trailers and gameplay at 1080p or higher when available. Export portrait clips at 1080 × 1920. For reusable gameplay footage, keep game audio and avoid commentary, captions, and promotional overlays.

Group clips by purpose, such as trailers, gameplay footage, and short clips. Use `assets/videos/` as a local working folder. Upload finished clips and the video archive as release assets or to a compatible download host, then register their URLs. Git ignores the working folder, the shared artwork checkout, and the generated press kit output.
