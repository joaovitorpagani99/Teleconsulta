require "test_helper"

class ProfessionalArea::DashboardControllerTest < ActionDispatch::IntegrationTest
  test "requires login" do
    get professional_root_url
    assert_redirected_to new_user_session_url
  end

  test "blocks patient" do
    sign_in users(:patient_user)

    get professional_root_url
    assert_redirected_to patient_root_url
    assert_equal "Esta area e exclusiva para profissionais.", flash[:alert]
  end
end
