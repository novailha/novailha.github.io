# frozen_string_literal: true

require 'cgi'
require 'date'
require 'fileutils'
require 'json'
require 'open3'
require 'tmpdir'
require 'uri'
require 'yaml'

class PressKit
  LANGUAGES = { 'en' => 'English', 'pt-BR' => 'Português (Brasil)' }.freeze
  ARCHIVE_DIRS = {
    'logos' => '02-logos', 'key_art' => '03-key-art',
    'screenshots' => '04-screenshots', 'steam_assets' => '05-steam-assets'
  }.freeze
  OUTPUT = 'assets/press/generated'
  MANIFEST = '_data/press_kit_manifest.json'
  STEAM_ASSETS = '_steam-assets'
  STEAM_REVISION = '.github/steam-assets-revision'
  PREFIX = 'robots-everywhere'

  def initialize
    @config = YAML.safe_load_file('_data/press_kit.yml')
    @site = YAML.safe_load_file('_data/site.yml')
    @website = YAML.safe_load_file('_config.yml').fetch('url')
    @updated = Date.iso8601(@config.fetch('updated'))
    @locales = LANGUAGES.to_h { |lang, _| [lang, YAML.safe_load_file("_data/#{lang}.yml")] }
    @contact = @site.fetch('email')
    @stem = "#{PREFIX}-press-kit"
    @image_tool = find_image_tool
  end

  def generate
    verify_steam_revision if File.directory?(STEAM_ASSETS)
    FileUtils.rm_rf(OUTPUT)
    FileUtils.rm_f(MANIFEST)
    Dir.mktmpdir('press-kit-') do |stage|
      output = File.join(stage, 'output')
      FileUtils.mkdir_p(output)
      assets = collect_assets(output)
      archives = { 'press' => build_press(stage, output, assets) }
      screenshots = assets.select { |asset| asset.fetch('category') == 'screenshots' }
      if screenshots.any?
        archives['screenshots'] = build_screenshots(stage, output, screenshots)
      end
      video = @config.fetch('video_kit')
      if present?(video['url'])
        uri = check_external(video.fetch('url'))
        unless File.basename(uri.path) == "#{PREFIX}-video-kit.zip"
          raise "The video kit URL must point to #{PREFIX}-video-kit.zip"
        end
        archives['video'] = video.merge('external' => true)
      end
      manifest = {
        'archives' => archives,
        'site_images' => build_site_images(output),
        'assets' => assets,
        'locales' => @locales.to_h { |lang, _| [lang, { 'facts' => facts(lang), 'usage' => usage(lang) }] }
      }
      json = JSON.pretty_generate(manifest) + "\n"
      File.write(File.join(output, 'manifest.json'), json)
      FileUtils.mkdir_p(File.dirname(OUTPUT))
      FileUtils.mv(output, OUTPUT)
      File.write(MANIFEST, json)
    end
  end

  def write_video_docs(directory)
    write_readme(directory, 'video_readme')
    write_media_usage(directory)
  end

  def verify_site
    manifest = JSON.parse(File.read(MANIFEST))
    expected = manifest.fetch('archives').values.map { |archive| archive.fetch('url') }
    expected += manifest.fetch('assets').map { |asset| asset.fetch('url') }
    %w[press-kit/index.html pt-br/press-kit/index.html].each do |page|
      html = File.read(File.join('_site', page))
      rendered = html.scan(/<a\b[^>]*\bdata-press-download\b[^>]*\bhref="([^"]+)"/)
                     .flatten.map { |url| CGI.unescapeHTML(url) }
      missing = expected - rendered
      raise "#{page} is missing download links: #{missing.join(', ')}" unless missing.empty?

      previews = manifest.fetch('assets').flat_map { |asset| asset.values_at('preview', 'preview_small').compact }
      (rendered + previews).uniq.each do |url|
        next unless url.start_with?('/')
        raise "#{page} links to missing file #{url}" unless File.file?("_site#{url}")
      end
    end
    raise 'Public manifest is missing' unless File.file?("_site/#{OUTPUT}/manifest.json")

    puts "Validated #{expected.uniq.size} download URLs on both press kit pages."
  end

  private

  def present?(value)
    value && !value.empty?
  end

  def fact(label, value, url = nil)
    { 'label' => label, 'value' => value, 'url' => url }
  end

  def facts(lang)
    locale = @locales.fetch(lang)
    copy = locale.fetch('press')
    rows = [
      fact(copy.fetch('title_label'), @site.fetch('game')),
      fact(copy.fetch('developer'), @site.fetch('studio'))
    ]
    rows << fact(copy.fetch('publisher'), @site['publisher']) if present?(@site['publisher'])
    locale.fetch('glance').fetch('rows').each do |row|
      rows << fact(row.fetch('k'), row.fetch('v')) unless row['id'] == 'studio'
    end
    rows << fact(copy.fetch('price_label'), copy['price']) if present?(copy['price'])
    steam = @site.fetch('steam_url')
    rows + [
      fact(copy.fetch('demo'), copy.fetch('demo_status')),
      fact(copy.fetch('steam'), steam, steam),
      fact(copy.fetch('website'), @website, @website),
      fact(copy.fetch('email'), @contact, "mailto:#{@contact}")
    ]
  end

  def expand(text)
    text.gsub(/%(studio|game|email)%/) do
      key = Regexp.last_match(1)
      @site.fetch(key)
    end
  end

  def usage(lang)
    copy = @locales.fetch(lang).fetch('press')
    paragraphs = @config.fetch('media_usage_approved') ? copy.fetch('usage') : [copy.fetch('usage_pending')]
    paragraphs.map { |paragraph| expand(paragraph) }
  end

  def bilingual
    LANGUAGES.map { |lang, label| "#{label}\n\n#{yield(lang)}" }.join("\n\n")
  end

  def write_text(root, name, body)
    path = File.join(root, name)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, "#{body}\n")
  end

  def write_media_usage(root)
    write_text(root, 'MEDIA-USAGE.txt', bilingual { |lang| usage(lang).join("\n\n") })
  end

  def write_readme(root, intro)
    game = @site.fetch('game')
    write_text(root, 'README.txt', "#{game}\n\n" + bilingual do |lang|
      copy = @locales.fetch(lang).fetch('press')
      [expand(copy.fetch(intro)), "#{copy.fetch('website')}: #{@website}",
       "#{copy.fetch('steam')}: #{@site.fetch('steam_url')}", "#{copy.fetch('email')}: #{@contact}"].join("\n")
    end)
  end

  def write_factsheets(root)
    LANGUAGES.each_key do |lang|
      locale = @locales.fetch(lang)
      copy = locale.fetch('press')
      rows = facts(lang).map { |row| "#{row.fetch('label')}: #{row.fetch('value')}" }
      write_text(root, "01-factsheet/factsheet-#{lang.downcase}.txt", rows.join("\n") + "\n\n" + copy.fetch('languages'))
      description = [expand(copy.fetch('short')), copy.fetch('medium'), locale.fetch('about').fetch('text'),
                     "#{copy.fetch('features_title')}\n" + copy.fetch('features').map { |feature| "- #{feature}" }.join("\n")]
      write_text(root, "01-factsheet/game-description-#{lang.downcase}.txt", description.join("\n\n"))
    end
    studio_steam = @site.fetch('socials').find { |social| social.fetch('name') == 'Steam' }
    write_text(root, '01-factsheet/about-the-studio.txt', bilingual do |lang|
      copy = @locales.fetch(lang).fetch('press')
      [expand(copy.fetch('studio')), "#{copy.fetch('website')}: #{@website}",
       ("#{copy.fetch('studio_steam')}: #{studio_steam.fetch('url')}" if studio_steam),
       "#{copy.fetch('email')}: #{@contact}"].compact.join("\n")
    end)
  end

  def local_path(url)
    unless url.start_with?('/') && url.split('/').drop(1).all? { |part| part.match?(/\A[\w-][\w.-]*\z/) }
      raise "Expected a site-relative file path, got #{url.inspect}"
    end
    url.delete_prefix('/')
  end

  def asset_path(url, output)
    relative = local_path(url)
    return relative unless relative.start_with?("#{OUTPUT}/")

    File.join(output, relative.delete_prefix("#{OUTPUT}/"))
  end

  def verify_steam_revision
    expected = File.read(STEAM_REVISION).strip
    actual, status = Open3.capture2('git', '-C', STEAM_ASSETS, 'rev-parse', 'HEAD')
    return if status.success? && expected == actual.strip

    raise "Check out Steam artwork revision #{expected} in #{STEAM_ASSETS} before building."
  end

  def stage_steam_asset(record, output)
    name = record.fetch('steam_file')
    unless name.match?(/\A[A-Za-z0-9][A-Za-z0-9_-]*\.png\z/)
      raise "Expected a PNG filename from the root of the Steam artwork repo: #{name}"
    end

    source = File.join(STEAM_ASSETS, name)
    raise "Steam artwork is missing from the pinned checkout: #{name}" unless File.file?(source)

    filename = archive_name(record)
    dir = File.join(output, 'steam')
    FileUtils.mkdir_p(dir)
    target = File.join(dir, filename)
    raise "Duplicate generated Steam artwork: #{filename}" if File.exist?(target)

    FileUtils.cp(source, target)
    "/#{OUTPUT}/steam/#{filename}"
  end

  def check_external(url)
    uri = URI.parse(url)
    unless uri.is_a?(URI::HTTPS) && uri.host && !uri.userinfo
      raise "Expected an HTTPS download URL, got #{url.inspect}"
    end
    system('curl', '--fail', '--silent', '--show-error', '--head', '--location',
           '--max-time', '30', '--proto', '=https', '--proto-redir', '=https', '--', url, out: File::NULL) ||
      raise("External download did not respond successfully to HEAD: #{url}")
    uri
  end

  def find_image_tool
    ENV.fetch('PATH').split(File::PATH_SEPARATOR).any? { |dir| File.executable?(File.join(dir, 'magick')) }
  end

  def image_command(command, *args)
    tool = @image_tool ? ['magick', *(command == 'identify' ? ['identify'] : [])] : [command]
    output, status = Open3.capture2(*tool, *args)
    raise "ImageMagick #{command} failed for #{args.last}" unless status.success?

    output
  end

  def build_site_images(output)
    images = @site.fetch('images', {})
    result = {}
    if present?(images['hero'])
      source = local_path(images.fetch('hero'))
      width = image_command('identify', '-ping', '-format', '%w', source).to_i
      result['hero'] = [800, 1600].map { |w| [w, width].min }.uniq.map do |w|
        name = "hero-#{w}.webp"
        image_command('convert', source, '-resize', "#{w}x", '-strip', '-quality', '72', File.join(output, name))
        { 'url' => "/#{OUTPUT}/#{name}", 'width' => w }
      end
    end
    if present?(images['key_art'])
      image_command('convert', local_path(images.fetch('key_art')), '-resize', '1200x630^', '-gravity',
                    'center', '-extent', '1200x630', '-strip', '-quality', '82', File.join(output, 'social.jpg'))
      result['key_art'] = "/#{OUTPUT}/social.jpg"
    end
    result
  end

  def collect_assets(output)
    ids = []
    @config.fetch('assets').filter_map do |record|
      next if record['enabled'] == false

      id = record.fetch('id')
      raise "Invalid or duplicate asset ID: #{id}" unless id.match?(/\A[a-z0-9-]+\z/) && !ids.include?(id)

      ids << id
      category = record.fetch('category')
      unless ARCHIVE_DIRS.key?(category) || category == 'videos'
        raise "Unknown category for #{id}: #{category}"
      end
      if present?(record['external_url'])
        raise "Only video assets can use an external download URL (#{id})" unless category == 'videos'

        url = record.fetch('external_url')
        check_external(url)
        external = true
      elsif record['steam_file']
        unless %w[steam_assets logos].include?(category)
          raise "Shared Steam artwork must use the steam_assets or logos category (#{id})"
        end
        next unless File.directory?(STEAM_ASSETS)

        url = stage_steam_asset(record, output)
        external = false
      else
        raise "Host video assets externally (#{id})" if category == 'videos'

        url = record.fetch('path')
        unless File.file?(local_path(url))
          raise "Required press kit asset #{id} is missing: #{url}" if record['required'] || record['home']

          next
        end
        external = false
      end

      preview = record['preview']
      preview_file = nil
      small = {}
      width = height = nil
      raster_logo = category == 'logos' && url.end_with?('.png')
      if (category == 'screenshots' || record['steam_file'] || raster_logo) && !present?(preview)
        preview = "/#{OUTPUT}/#{id}.webp"
        preview_file = File.join(output, "#{id}.webp")
        size = raster_logo ? '640x640>' : '960x540>'
        image_command('convert', asset_path(url, output), '-resize', size, '-strip', '-quality', '82', preview_file)
        small_width = category == 'screenshots' ? 720 : 320
      elsif category != 'videos' || present?(preview)
        preview = url unless present?(preview)
        preview_file = asset_path(preview, output)
        raise "Preview for #{id} is missing: #{preview}" unless File.file?(preview_file)
      end

      if preview_file
        width, height = image_command('identify', '-ping', '-format', '%w %h', preview_file).split.map(&:to_i)
        if small_width && width > small_width
          name = "#{id}-small.webp"
          image_command('convert', asset_path(url, output), '-resize', "#{small_width}x", '-strip',
                        '-quality', '76', File.join(output, name))
          small = { 'preview_small' => "/#{OUTPUT}/#{name}", 'small_width' => small_width }
        end
      end
      asset = record.reject { |key, _| key == 'steam_file' }
                    .merge('url' => url, 'external' => external, 'preview' => preview,
                           'width' => width, 'height' => height).merge(small)
      LANGUAGES.each_key do |lang|
        copy = asset.fetch(lang)
        unless present?(copy['title']) && (!preview_file || present?(copy['alt']))
          raise "Missing #{lang} title or preview alt text for #{id}"
        end
      end
      asset
    end
  end

  def archive_name(asset)
    name = asset.fetch('archive_name')
    unless name.match?(/\A[a-z0-9][a-z0-9.-]*\z/)
      raise "Invalid archive filename: #{name}"
    end
    name
  end

  def copy_asset(asset, dir, output)
    name = archive_name(asset)
    FileUtils.mkdir_p(dir)
    target = File.join(dir, name)
    raise "Duplicate archive entry: #{target}" if File.exist?(target)

    FileUtils.cp(asset_path(asset.fetch('url'), output), target)
  end

  def build_press(stage, output, assets)
    root = File.join(stage, @stem)
    write_readme(root, 'readme')
    write_media_usage(root)
    write_factsheets(root)
    assets.each do |asset|
      next if asset['external'] || asset['include_in_archive'] == false

      copy_asset(asset, File.join(root, ARCHIVE_DIRS.fetch(asset.fetch('category'))), output)
    end
    zip(stage, output, @stem)
  end

  def build_screenshots(stage, output, screenshots)
    stem = "#{PREFIX}-screenshots"
    root = File.join(stage, stem)
    screenshots.each { |asset| copy_asset(asset, root, output) }
    write_media_usage(root)
    zip(stage, output, stem)
  end

  def zip(stage, output, stem)
    entries = Dir.glob("#{stem}/**/*", base: stage).select { |path| File.file?(File.join(stage, path)) }.sort
    time = Time.utc(@updated.year, @updated.month, @updated.day)
    entries.each do |entry|
      path = File.join(stage, entry)
      File.chmod(0o644, path)
      File.utime(time, time, path)
    end
    archive = "#{stem}.zip"
    system({ 'TZ' => 'UTC', 'ZIPOPT' => nil }, 'zip', '-q', '-X', '-9', "output/#{archive}", *entries, chdir: stage) ||
      raise("Could not create #{archive}. Install Info-ZIP and try again.")
    bytes = File.size(File.join(output, archive))
    { 'url' => "/#{OUTPUT}/#{archive}", 'bytes' => bytes,
      'size_mb' => format('%.1f', bytes / 1_000_000.0), 'updated' => @updated.iso8601 }
  end
end

Dir.chdir(File.expand_path('..', __dir__)) do
  kit = PressKit.new
  case ARGV.shift
  when nil, 'build'
    kit.generate
    abort 'Jekyll build failed' unless system('bundle', 'exec', 'jekyll', 'build', '--baseurl', '')
    kit.verify_site
  when 'generate'
    kit.generate
  when 'video-docs'
    kit.write_video_docs(ARGV.fetch(0))
  else
    abort 'Usage: ruby scripts/build_press_kit.rb [build | generate | video-docs DIRECTORY]'
  end
end
