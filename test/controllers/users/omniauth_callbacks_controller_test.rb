require "test_helper"

class Users::OmniauthCallbacksControllerTest < ActionDispatch::IntegrationTest
  setup do
    OmniAuth.config.test_mode = true
  end

  teardown do
    OmniAuth.config.mock_auth[:google_oauth2] = nil
    OmniAuth.config.test_mode = false
  end

  test "existing user signs in with google and gets linked" do
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: "google_oauth2", uid: "google-123",
      info: { email: users(:patient_user).email, name: "Camila", email_verified: true }
    )

    post user_google_oauth2_omniauth_authorize_path
    follow_redirect!

    assert_redirected_to patient_root_path
    assert_equal "google-123", users(:patient_user).reload.uid
  end

  test "new user with a chosen role goes to the profile step" do
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: "google_oauth2", uid: "google-456",
      info: { email: "novo.google@example.com", name: "Novo Google", email_verified: true }
    )

    post user_google_oauth2_omniauth_authorize_path(role: "patient")
    follow_redirect!

    assert_redirected_to profile_users_registration_path
  end

  test "new user finishes the signup without typing a password" do
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: "google_oauth2", uid: "google-789",
      info: { email: "cadastro.google@example.com", name: "Cadastro Google", email_verified: true }
    )
    post user_google_oauth2_omniauth_authorize_path(role: "patient")
    follow_redirect!

    post user_registration_url, params: { user: { patient_attributes: { full_name: "Cadastro Google", phone: "11999990000" } } }

    assert_redirected_to patient_root_url
    assert_equal "google-789", User.find_by!(email: "cadastro.google@example.com").uid
  end

  test "new user without a role is sent to choose the account type" do
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: "google_oauth2", uid: "google-000",
      info: { email: "sem.papel@example.com", name: "Sem Papel", email_verified: true }
    )

    post user_google_oauth2_omniauth_authorize_path
    follow_redirect!

    assert_redirected_to new_user_registration_path
    assert_equal "Escolha o tipo de conta para concluir o cadastro com o Google.", flash[:alert]
  end

  test "unverified google email is rejected" do
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: "google_oauth2", uid: "google-111",
      info: { email: users(:patient_user).email, name: "Camila", email_verified: false }
    )

    post user_google_oauth2_omniauth_authorize_path
    follow_redirect!

    assert_redirected_to new_user_session_path
    assert_nil users(:patient_user).reload.uid
  end

  test "login page offers google sign in" do
    get new_user_session_path

    assert_match "Entrar com Google", response.body
  end
end
