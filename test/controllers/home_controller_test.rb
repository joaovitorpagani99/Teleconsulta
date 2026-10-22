require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "root loads" do
    get root_url
    assert_response :success
    assert_select "a[href='#{new_user_registration_path}']", text: "Começar agora"
    assert_select "a[href='#']", 0
  end
end
