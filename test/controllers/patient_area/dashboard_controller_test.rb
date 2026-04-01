require "test_helper"

class PatientArea::DashboardControllerTest < ActionDispatch::IntegrationTest
  test "requires login" do
    get patient_root_url
    assert_redirected_to new_user_session_url
  end

  test "blocks professional" do
    sign_in users(:professional_user)

    get patient_root_url
    assert_redirected_to professional_root_url
    assert_equal "Esta area e exclusiva para pacientes.", flash[:alert]
  end
end
