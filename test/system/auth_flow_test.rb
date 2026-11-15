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

  test "registration page starts with role selection cards" do
    visit new_user_registration_path

    assert_text "Junte-se a nós!"
    assert_text "Paciente"
    assert_text "Psicólogo"
    assert_no_field "Email*"
  end

  test "registration account step is framed after selecting a role" do
    visit new_user_registration_path(role: "professional")

    assert_text "Crie sua conta profissional"
    assert_text "Cadastro profissional"
    assert_text "Na próxima etapa você informa CRP, especialidades e apresentação."
    assert_field "Nome profissional"

    visit new_user_registration_path(role: "patient")

    assert_text "Crie sua conta de paciente"
    assert_text "Cadastro paciente"
    assert_text "Na próxima etapa você informa telefone e data de nascimento."
    assert_field "Nome completo"
  end

  test "patient is blocked from professional area" do
    login_as users(:patient_user), scope: :user

    visit professional_root_path
    assert_text "Voce nao tem permissao para acessar esta pagina."
  end

  test "professional is blocked from patient area" do
    login_as users(:professional_user), scope: :user

    visit patient_root_path
    assert_text "Voce nao tem permissao para acessar esta pagina."
  end
end
