# Nova Ilha Estúdio website

This bilingual Jekyll site uses `_data/site.yml` for shared studio and game metadata and `_data/en.yml` / `_data/pt-BR.yml` for translated content. Both press kit URLs use the same [press kit layout](_layouts/press-kit.html).

## Build and preview

Install the Ruby gems with Bundler. The media build also needs ImageMagick (with WebP support) and Info-ZIP. Install `curl` when validating externally hosted video downloads.

```sh
bundle install
bundle exec ruby scripts/build_press_kit.rb
```

This command generates the ZIP archives and gallery thumbnails, runs Jekyll, and checks the download links on both rendered press kit pages. The main download is served at `/assets/press/generated/robots-everywhere-press-kit.zip`. The public manifest at `/assets/press/generated/manifest.json` lists available assets, ZIP sizes and update dates. Generated files are ignored by Git and replaced on each build.

For a live preview, run `bundle exec ruby scripts/build_press_kit.rb generate` before `bundle exec jekyll serve`. Rerun generation after changing assets, facts, or permissions. The existing GitHub Pages Actions workflow runs the full build before uploading `_site`. An authorized push to `master` or a manual run of that workflow deploys the site.

## Update images and game information

- Add each screenshot original under `assets/img/screenshots/`. Register it in `_data/press_kit.yml` with category `screenshots`, a unique `id`, site-relative `path`, and descriptive `archive_name`. Set `required: true` for files that must be present. Set `home: true` only if the screenshot should also appear on the homepage. The generator creates a WebP thumbnail for the press page. Download links and ZIPs use the original file.
- Use the [press asset guide](PRESS-KIT-ASSETS.md) for artwork formats and storage. Register branding with category `logos` or `key_art`. Use a matching extension in `archive_name`. The original also serves as the preview unless a site-relative `preview` is configured. Use `include_in_archive: false` to provide an individual download without including it in the main ZIP.
- For each entry, add `title` and, for previews, `alt` under both `en` and `pt-BR`. Add a localized `description` if useful. Set `enabled: false` to keep an entry unpublished. Missing optional originals are skipped. A supplied preview must exist.
- Update facts shared with the homepage under `glance.rows` in both locale files. Update the press descriptions, feature lists, demo status, and studio copy under `press`, and the shared narrative under `about.text`. Set `publisher` in `_data/site.yml` once confirmed. Add an official price in both locale files under `press.price` once established. Keep the supported game languages separate from Steam store translation languages.
- Update `updated` in `_data/press_kit.yml` when the main archive changes. The same ISO date is used in the manifest and normalized ZIP entry timestamps.

## Use the shared Steam artwork

The originals live in the [shared Steam artwork repository](https://github.com/novailha/robots-everywhere-steam-assets). Run these commands from the website root to include the artwork in a local build:

```sh
git clone https://github.com/novailha/robots-everywhere-steam-assets.git _steam-assets
git -C _steam-assets checkout --detach "$(cat .github/steam-assets-revision)"
```

Only files listed under `steam_file` in `_data/press_kit.yml` are copied into the website downloads and the ZIP. The build generates WebP previews and excludes the artwork checkout from Jekyll. GitHub Pages automatically fetches the pinned revision. To update the artwork, push a new commit to the artwork repository, update `.github/steam-assets-revision`, and check out the same revision locally. The game repo pins its own revision through its Steam artwork submodule.

## Publish video assets

Use `assets/videos/` as a local drop folder for source videos and files prepared for upload. Git ignores the folder and Jekyll excludes it from the published site.

1. Organize exports under `assets/videos/press-kit/robots-everywhere-video-kit/` using the [press asset guide](PRESS-KIT-ASSETS.md#video). Generate the bilingual archive documents with `bundle exec ruby scripts/build_press_kit.rb video-docs assets/videos/press-kit/robots-everywhere-video-kit`.
2. ZIP the kit directory as `robots-everywhere-video-kit.zip` and upload the ZIP and individual MP4 files to a public GitHub Release with a versioned tag such as `video-kit-v1.0.0`. Publish a new version when the kit contents or media usage terms change.
3. Set `video_kit.url` in `_data/press_kit.yml` to the release's ZIP download URL. Optional `size_mb` is in decimal megabytes. For each individual download, use category `videos`, set `external_url` to the MP4 download URL, and add titles in both languages. A local preview image and localized alt text are optional.

## Approve media usage

Review the proposed permissions in `press.usage` in both locale files. After studio approval, set `media_usage_approved: true` in `_data/press_kit.yml` and update the archive date. Before approval, the site and generated documents direct reuse requests to the studio. Regenerate the video kit documents before uploading or replacing an external ZIP.
