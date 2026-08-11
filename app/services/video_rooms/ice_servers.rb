require "json"
require "net/http"
require "uri"

module VideoRooms
  class IceServers
    ENDPOINT = "https://rtc.live.cloudflare.com/v1/turn/keys".freeze
    DEFAULT_TTL = 2.hours.to_i
    MIN_TTL = 5.minutes.to_i
    MAX_TTL = 48.hours.to_i
    ALLOWED_URL_SCHEMES = %w[stun turn turns].freeze
    FALLBACK_ICE_SERVERS = [
      { "urls" => "stun:stun.l.google.com:19302" },
      { "urls" => "stun:stun1.l.google.com:19302" }
    ].freeze

    class ProviderError < StandardError; end

    class << self
      def call
        new.call
      end

      private

      def configured_key_id
        ENV["CLOUDFLARE_TURN_KEY_ID"].presence || Rails.application.credentials.dig(:cloudflare, :turn_key_id)
      end

      def configured_api_token
        ENV["CLOUDFLARE_TURN_API_TOKEN"].presence || Rails.application.credentials.dig(:cloudflare, :turn_api_token)
      end

      def configured_ttl
        ENV.fetch("TURN_CREDENTIAL_TTL_SECONDS", DEFAULT_TTL).to_i.clamp(MIN_TTL, MAX_TTL)
      end
    end

    def initialize(
      key_id: self.class.send(:configured_key_id),
      api_token: self.class.send(:configured_api_token),
      ttl: self.class.send(:configured_ttl),
      http_builder: nil,
      logger: Rails.logger
    )
      @key_id = key_id
      @api_token = api_token
      @ttl = ttl.to_i.clamp(MIN_TTL, MAX_TTL)
      @http_builder = http_builder || method(:build_http)
      @logger = logger
    end

    def call
      return fallback_result unless configured?

      ice_servers = request_ice_servers
      return fallback_result unless turn_available?(ice_servers)

      { ice_servers:, turn_available: true }
    rescue JSON::ParserError, ProviderError, SocketError, SystemCallError,
      Timeout::Error, OpenSSL::SSL::SSLError, EOFError, IOError => error
      @logger.warn("[video-room] TURN indisponivel; usando STUN (#{error.class})")
      fallback_result
    end

    private

    def configured?
      @key_id.present? && @api_token.present?
    end

    def request_ice_servers
      uri = URI("#{ENDPOINT}/#{URI.encode_www_form_component(@key_id)}/credentials/generate-ice-servers")
      request = Net::HTTP::Post.new(uri)
      request["Authorization"] = "Bearer #{@api_token}"
      request["Content-Type"] = "application/json"
      request["Accept"] = "application/json"
      request.body = { ttl: @ttl }.to_json

      response = @http_builder.call(uri).request(request)
      raise ProviderError, "HTTP #{response.code}" unless response.code.to_i.between?(200, 299)

      normalize_ice_servers(JSON.parse(response.body).fetch("iceServers"))
    rescue KeyError => error
      raise ProviderError, error.message
    end

    def build_http(uri)
      Net::HTTP.new(uri.host, uri.port).tap do |http|
        http.use_ssl = true
        http.open_timeout = 2
        http.read_timeout = 4
      end
    end

    def normalize_ice_servers(servers)
      Array(servers).first(10).filter_map do |server|
        next unless server.is_a?(Hash)

        urls = Array(server["urls"]).filter_map do |url|
          url = url.to_s
          url if ALLOWED_URL_SCHEMES.include?(url.split(":", 2).first)
        end
        next if urls.empty?

        uses_turn = urls.any? { |url| url.start_with?("turn:", "turns:") }
        next if uses_turn && (server["username"].blank? || server["credential"].blank?)

        normalized = { "urls" => server["urls"].is_a?(Array) ? urls : urls.first }
        normalized["username"] = server["username"] if uses_turn
        normalized["credential"] = server["credential"] if uses_turn
        normalized
      end
    end

    def turn_available?(ice_servers)
      ice_servers.any? do |server|
        Array(server["urls"]).any? { |url| url.start_with?("turn:", "turns:") }
      end
    end

    def fallback_result
      { ice_servers: FALLBACK_ICE_SERVERS.map(&:dup), turn_available: false }
    end
  end
end
