# Nova Ilha Estúdio website

Bilingual Jekyll site with press kits in English and Brazilian Portuguese.

## Build and preview

Requires Ruby, Bundler, ImageMagick with WebP support, Info-ZIP, and curl.

```sh
bundle install
bundle exec ruby scripts/build_press_kit.rb
```

The build generates ZIPs, responsive gallery and hero images, and a social sharing image, then checks both press kit pages for broken download links. For a live preview, run `bundle exec ruby scripts/build_press_kit.rb generate` before `bundle exec jekyll serve`. Regenerate after editing press kit assets or the hero and key art in `_data/site.yml`. When changing `trailer_id`, update the two WebP poster sizes in `assets/img/`. GitHub Actions deploys the site to Pages on pushes to `master`.

## Update the press kit

- Edit shared game and studio metadata in [`_data/site.yml`](_data/site.yml) and translated copy in [`en.yml`](_data/en.yml) and [`pt-BR.yml`](_data/pt-BR.yml). The homepage and press kit share facts under `glance.rows`.
- Register images and videos in [`_data/press_kit.yml`](_data/press_kit.yml). Give each asset an ID and titles in both languages. Add translated alt text for previews. See the [press asset guide](PRESS-KIT-ASSETS.md) for formats and storage.
- Bump `updated` when the main archive changes.

## Use the shared Steam artwork

For local builds, clone the artwork repository and check out the pinned revision. GitHub Actions does this automatically.

```sh
git clone https://github.com/novailha/robots-everywhere-steam-assets.git _steam-assets
git -C _steam-assets checkout --detach "$(cat .github/steam-assets-revision)"
```

The build includes only artwork listed under `steam_file` in the press kit config. Update `.github/steam-assets-revision` to use a newer artwork commit.

## Publish video assets

1. Prepare exports in a fresh kit directory under the ignored `assets/videos/` folder. Generate its bilingual `README.txt` and `MEDIA-USAGE.txt` with `bundle exec ruby scripts/build_press_kit.rb video-docs KIT_DIRECTORY`.
2. Package `robots-everywhere-video-kit.zip` and upload it with the individual MP4s to a versioned public GitHub Release.
3. Set `video_kit.url` and each video entry's `external_url` to the release download URLs.

## Steam UTM links

Keep `steam_url` in [`_data/site.yml`](_data/site.yml) untracked for press coverage and downloadable factsheets. For on-site Steam links, use `{{ s.steam_url | steam_utm: 'homepage' | escape }}` with the appropriate placement. The filter adds `utm_source=novailha`, `utm_medium=website`, and `utm_campaign=evergreen` in both languages.

Use lowercase snake_case for `utm_content`. Existing placements are `homepage` for both homepage CTAs, `press_kit` for the press kit CTA, and `footer` for the site footer. Use `game_page`, `navigation`, `devlog`, or `trailer` when adding links to those placements. To add a new placement, update the allowlist in [the filter](_plugins/steam_utm.rb).
