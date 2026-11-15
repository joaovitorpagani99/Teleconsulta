require "json"
require "net/http"
require "uri"

module VideoRooms
  # Pede à Cloudflare credenciais TURN temporárias para a videochamada.
  # Nunca falha: sem configuração ou com erro no provedor, devolve STUN público.
  class IceServers
    ENDPOINT = "https://rtc.live.cloudflare.com/v1/turn/keys".freeze
    DEFAULT_TTL = 2.hours.to_i
    MIN_TTL = 5.minutes.to_i
    MAX_TTL = 48.hours.to_i
    MAX_SERVERS = 10
    FALLBACK_ICE_SERVERS = [
      { "urls" => "stun:stun.l.google.com:19302" },
      { "urls" => "stun:stun1.l.google.com:19302" }
    ].freeze

    class ProviderError < StandardError; end

    private_constant :ENDPOINT, :DEFAULT_TTL, :MIN_TTL, :MAX_TTL, :MAX_SERVERS,
                     :FALLBACK_ICE_SERVERS, :ProviderError

    def self.call
      new.call
    end

    def initialize(
      key_id: configured_key_id,
      api_token: configured_api_token,
      ttl: configured_ttl,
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

      servers = request_ice_servers
      return fallback_result unless servers.any?(&:turn?)

      { ice_servers: servers.map(&:to_h), turn_available: true }
    rescue JSON::ParserError, ProviderError, SocketError, SystemCallError,
      Timeout::Error, OpenSSL::SSL::SSLError, EOFError, IOError => error
      @logger.warn("[video-room] TURN indisponivel; usando STUN (#{error.class})")
      fallback_result
    end

    private

    def configured_key_id
      ENV["CLOUDFLARE_TURN_KEY_ID"].presence || Rails.application.credentials.dig(:cloudflare, :turn_key_id)
    end

    def configured_api_token
      ENV["CLOUDFLARE_TURN_API_TOKEN"].presence || Rails.application.credentials.dig(:cloudflare, :turn_api_token)
    end

    def configured_ttl
      ENV.fetch("TURN_CREDENTIAL_TTL_SECONDS", DEFAULT_TTL)
    end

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

      entries = JSON.parse(response.body).fetch("iceServers")
      Array(entries).first(MAX_SERVERS).filter_map { |entry| IceServer.from_provider(entry) }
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

    def fallback_result
      { ice_servers: FALLBACK_ICE_SERVERS.map(&:dup), turn_available: false }
    end
  end
end
