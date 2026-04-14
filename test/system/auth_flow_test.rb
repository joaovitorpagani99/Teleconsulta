require "application_system_test_case"

class AuthFlowTest < ApplicationSystemTestCase
  test "login page uses a single access flow" do
    visit new_user_session_path

    assert_text "Entre com seu email e senha. O sistema identifica automaticamente se sua conta e de paciente ou profissional."
    assert_no_text "Para se conectar, selecione o seu tipo de conta."
    assert_no_button "Paciente"
    assert_no_button "Psicólogo"
  end

  test "registration page does not show google signup" do
    visit new_user_registration_path

    assert_no_text "Registrar usando Google"
    assert_no_text "Sign in with Google"
  end

  test "registration page differentiates patient and professional accounts" do
    visit new_user_registration_path

    assert_text "Tipo de conta"
    assert_field "Paciente", type: "radio", checked: true
    assert_field "Profissional", type: "radio"
    assert_text "Para quem deseja buscar atendimento e agendar consultas."
    assert_text "Para psicologos e profissionais que vao atender pela plataforma."
  end

  test "patient is blocked from professional area" do
    login_as users(:patient_user), scope: :user

    visit professional_root_path
    assert_text "Esta area e exclusiva para profissionais."
  end

  test "professional is blocked from patient area" do
    login_as users(:professional_user), scope: :user

    visit patient_root_path
    assert_text "Esta area e exclusiva para pacientes."
  end
end
