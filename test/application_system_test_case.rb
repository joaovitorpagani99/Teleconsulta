require "test_helper"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  # Navegador de verdade: as telas dependem de Turbo, Stimulus, Action Cable e
  # WebRTC, que o rack_test nao executa. Camera e microfone sao falsos para a
  # sala de video funcionar sem dispositivo e sem pedir permissao.
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 900 ] do |options|
    options.add_argument("--use-fake-ui-for-media-stream")
    options.add_argument("--use-fake-device-for-media-stream")
  end

  include Warden::Test::Helpers

  setup { Warden.test_mode! }
  teardown { Warden.test_reset! }
end
