require 'rubygems'
require 'json'
require 'open-uri'
require 'uri'
require 'rest-client'

class Mastodon
  def initialize(site, bearer_token)
    @bearer_token = bearer_token
    @site = site
  end

  def toot(message)
    payload = { status: message, visibility: "public" }
    post_status_url = "#{@site}/api/v1/statuses"
    resp = RestClient.post(post_status_url, payload, { "Authorization": "Bearer #{@bearer_token}"})
    if resp.code == 200
      puts "Tooted!"
      puts resp.body
    else
      puts "Error sending toot: #{message}"
      puts resp.code
      puts resp.body
    end
  end
end

