require "test_helper"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :rack_test

  include Warden::Test::Helpers

  setup { Warden.test_mode! }
  teardown { Warden.test_reset! }
end
