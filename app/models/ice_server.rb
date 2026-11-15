# Um servidor STUN/TURN que o navegador usa para abrir a videochamada.
#
# A resposta do provedor TURN é dado externo: `from_provider` só aceita
# entradas com protocolo ICE e, quando é TURN, com usuário e senha.
# Qualquer outra coisa vira nil e é descartada.
class IceServer
  ALLOWED_URL_SCHEMES = %w[stun turn turns].freeze
  TURN_PREFIXES = %w[turn: turns:].freeze
  private_constant :ALLOWED_URL_SCHEMES, :TURN_PREFIXES

  def self.from_provider(entry)
    return unless entry.is_a?(Hash)

    raw_urls = entry["urls"]
    urls = Array(raw_urls).map(&:to_s).select { |url| ALLOWED_URL_SCHEMES.include?(url.split(":", 2).first) }
    return if urls.empty?

    server = new(
      urls: urls,
      single_url: !raw_urls.is_a?(Array),
      username: entry["username"],
      credential: entry["credential"]
    )
    return if server.turn? && !server.credentials?

    server
  end

  def initialize(urls:, single_url:, username:, credential:)
    @urls = urls
    @single_url = single_url
    @username = username
    @credential = credential
  end

  def turn?
    @urls.any? { |url| url.start_with?(*TURN_PREFIXES) }
  end

  def credentials?
    @username.present? && @credential.present?
  end

  # Formato que o RTCPeerConnection do navegador espera.
  def to_h
    hash = { "urls" => @single_url ? @urls.first : @urls }
    return hash unless turn?

    hash.merge("username" => @username, "credential" => @credential)
  end
end
