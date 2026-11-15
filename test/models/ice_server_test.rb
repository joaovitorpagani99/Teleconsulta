require "test_helper"

class IceServerTest < ActiveSupport::TestCase
  test "keeps a STUN server without credentials" do
    server = IceServer.from_provider("urls" => "stun:stun.cloudflare.com:3478")

    assert_equal({ "urls" => "stun:stun.cloudflare.com:3478" }, server.to_h)
  end

  test "keeps a TURN server with its credentials" do
    server = IceServer.from_provider(
      "urls" => "turns:turn.cloudflare.com:443?transport=tcp",
      "username" => "temporary-user",
      "credential" => "temporary-credential"
    )

    assert_equal(
      {
        "urls" => "turns:turn.cloudflare.com:443?transport=tcp",
        "username" => "temporary-user",
        "credential" => "temporary-credential"
      },
      server.to_h
    )
  end

  test "keeps urls as a list when the provider sent a list" do
    server = IceServer.from_provider("urls" => [ "stun:stun.cloudflare.com:3478" ])

    assert_equal({ "urls" => [ "stun:stun.cloudflare.com:3478" ] }, server.to_h)
  end

  test "drops urls whose scheme is not ICE" do
    server = IceServer.from_provider("urls" => [ "https://example.com/not-ice", "stun:stun.cloudflare.com:3478" ])

    assert_equal({ "urls" => [ "stun:stun.cloudflare.com:3478" ] }, server.to_h)
  end

  test "discards an entry with only non-ICE urls" do
    assert_nil IceServer.from_provider("urls" => "https://example.com/not-ice")
  end

  test "discards a TURN server without credentials" do
    assert_nil IceServer.from_provider("urls" => "turn:turn.cloudflare.com:3478", "username" => "temporary-user")
  end

  test "discards an entry that is not a hash" do
    assert_nil IceServer.from_provider("stun:stun.cloudflare.com:3478")
  end

  test "does not send credentials for a STUN server" do
    server = IceServer.from_provider(
      "urls" => "stun:stun.cloudflare.com:3478",
      "username" => "temporary-user",
      "credential" => "temporary-credential"
    )

    assert_equal({ "urls" => "stun:stun.cloudflare.com:3478" }, server.to_h)
  end

  test "is TURN when any url uses turn or turns" do
    server = IceServer.from_provider(
      "urls" => [ "stun:stun.cloudflare.com:3478", "turn:turn.cloudflare.com:3478" ],
      "username" => "temporary-user",
      "credential" => "temporary-credential"
    )

    assert server.turn?
  end
end
