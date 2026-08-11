require "test_helper"

class VideoRooms::IceServersTest < ActiveSupport::TestCase
  Response = Data.define(:code, :body)

  class FakeHttp
    attr_reader :last_request

    def initialize(response)
      @response = response
    end

    def request(request)
      @last_request = request
      @response
    end
  end

  test "solicita credenciais temporarias e devolve servidores TURN" do
    response = Response.new(
      code: "201",
      body: {
        iceServers: [
          { urls: [ "stun:stun.cloudflare.com:3478" ] },
          {
            urls: [ "turn:turn.cloudflare.com:3478?transport=udp", "turns:turn.cloudflare.com:443?transport=tcp" ],
            username: "temporary-user",
            credential: "temporary-credential"
          }
        ]
      }.to_json
    )
    http = FakeHttp.new(response)

    result = VideoRooms::IceServers.new(
      key_id: "turn-key-id",
      api_token: "server-api-token",
      ttl: 7_200,
      http_builder: ->(_uri) { http }
    ).call

    assert result[:turn_available]
    assert_equal 2, result[:ice_servers].size
    assert_equal "Bearer server-api-token", http.last_request["Authorization"]
    assert_equal({ "ttl" => 7_200 }, JSON.parse(http.last_request.body))
    assert_equal "/v1/turn/keys/turn-key-id/credentials/generate-ice-servers", http.last_request.path
  end

  test "usa STUN publico quando a integracao nao esta configurada" do
    result = VideoRooms::IceServers.new(key_id: nil, api_token: nil).call

    assert_not result[:turn_available]
    assert_equal [
      { "urls" => "stun:stun.l.google.com:19302" },
      { "urls" => "stun:stun1.l.google.com:19302" }
    ], result[:ice_servers]
  end

  test "usa STUN publico quando o provedor falha sem expor o token" do
    http = FakeHttp.new(Response.new(code: "503", body: "indisponivel"))
    logged_messages = []
    logger = Object.new
    logger.define_singleton_method(:warn) { |message| logged_messages << message }

    result = VideoRooms::IceServers.new(
      key_id: "turn-key-id",
      api_token: "server-api-token",
      http_builder: ->(_uri) { http },
      logger:
    ).call

    assert_not result[:turn_available]
    assert_equal 2, result[:ice_servers].size
    assert_equal 1, logged_messages.size
    assert_not_includes logged_messages.first, "server-api-token"
  end

  test "descarta servidores sem protocolo ICE permitido" do
    response = Response.new(
      code: "201",
      body: {
        iceServers: [
          { urls: "https://example.com/not-ice" },
          {
            urls: "turns:turn.cloudflare.com:443?transport=tcp",
            username: "temporary-user",
            credential: "temporary-credential"
          }
        ]
      }.to_json
    )

    result = VideoRooms::IceServers.new(
      key_id: "turn-key-id",
      api_token: "server-api-token",
      http_builder: ->(_uri) { FakeHttp.new(response) }
    ).call

    assert result[:turn_available]
    assert_equal 1, result[:ice_servers].size
    assert_equal "turns:turn.cloudflare.com:443?transport=tcp", result[:ice_servers].first["urls"]
  end
end
