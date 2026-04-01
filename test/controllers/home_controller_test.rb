require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "root loads" do
    get root_url
    assert_response :success
  end

  test "dashboard redirects to sign in when logged out" do
    get dashboard_url
    assert_redirected_to new_user_session_url
  end

  test "dashboard redirects patient to patient app root" do
    sign_in users(:patient_user)

    get dashboard_url
    assert_redirected_to patient_root_url
  end

  test "dashboard redirects professional to professional app root" do
    sign_in users(:professional_user)

    get dashboard_url
    assert_redirected_to professional_root_url
  end
end
