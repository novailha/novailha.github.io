# frozen_string_literal: true

require 'liquid'
require 'uri'

# Build Steam store links at Jekyll build time. The evergreen campaign groups
# year-round website traffic separately from campaigns such as launch_week.
# utm_content identifies the link's placement. Steamworks counts visits and
# eligible wishlist conversions. Press factsheets use the clean store URL.
module SteamUtm
  CAMPAIGN = {
    'utm_source' => 'novailha',
    'utm_medium' => 'website',
    'utm_campaign' => 'evergreen'
  }.freeze
  PLACEMENTS = %w[homepage game_page press_kit navigation footer devlog trailer].freeze

  def steam_utm(url, placement)
    return url if url.to_s.empty?

    uri = URI.parse(url)
    return url unless steam_app_page?(uri)

    unless PLACEMENTS.include?(placement)
      raise ArgumentError, "Unknown Steam UTM placement: #{placement.inspect}"
    end

    query = uri.query.to_s.split('&').reject do |parameter|
      key = URI.decode_www_form_component(parameter.split('=', 2).first.to_s)
      key.downcase.start_with?('utm_')
    end
    query << URI.encode_www_form(CAMPAIGN.merge('utm_content' => placement))
    uri.query = query.join('&')
    uri.to_s
  end

  private

  def steam_app_page?(uri)
    uri.is_a?(URI::HTTPS) && uri.host == 'store.steampowered.com' &&
      uri.port == 443 && uri.userinfo.nil? && uri.path.match?(%r{\A/app/[0-9]+(?:/[^/]+)?/?\z})
  end
end

Liquid::Template.register_filter(SteamUtm)
