require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "root loads" do
    get root_url
    assert_response :success
    assert_select "a[href='#{new_user_registration_path}']", text: "Começar agora"
    assert_select "a[href='#']", 0
  end

  test "footer links to the privacy policy and the terms of use" do
    get root_url

    assert_select "footer a[href=?]", privacy_policy_path
    assert_select "footer a[href=?]", terms_path
  end
end
