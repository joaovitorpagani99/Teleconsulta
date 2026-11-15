require "test_helper"

class AppEntryControllerTest < ActionDispatch::IntegrationTest
  test "redirects a patient to the patient dashboard" do
    sign_in users(:patient_user)

    get app_entry_path

    assert_redirected_to patient_root_path
  end

  test "redirects a professional to the professional dashboard" do
    sign_in users(:professional_user)

    get app_entry_path

    assert_redirected_to professional_root_path
  end

  test "sends visitors to sign in" do
    get app_entry_path

    assert_redirected_to new_user_session_path
  end
end
