require "test_helper"

class DashboardsControllerTest < ActionDispatch::IntegrationTest
  test "dashboard requires login" do
    get dashboard_url
    assert_redirected_to new_user_session_url
  end

  test "dashboard redirects patient to patient dashboard" do
    sign_in users(:patient_user)

    get dashboard_url
    assert_redirected_to patient_root_url
  end

  test "dashboard redirects professional to professional dashboard" do
    sign_in users(:professional_user)

    get dashboard_url
    assert_redirected_to professional_root_url
  end

  test "patient dashboard blocks professional" do
    sign_in users(:professional_user)

    get patient_dashboard_url
    assert_redirected_to professional_root_url
    assert_equal "Esta area e exclusiva para pacientes.", flash[:alert]
  end

  test "professional dashboard blocks patient" do
    sign_in users(:patient_user)

    get professional_dashboard_url
    assert_redirected_to patient_root_url
    assert_equal "Esta area e exclusiva para profissionais.", flash[:alert]
  end
end
