require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "root loads" do
    get root_url
    assert_response :success
  end
end
