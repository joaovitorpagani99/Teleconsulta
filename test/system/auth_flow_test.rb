require "application_system_test_case"

class AuthFlowTest < ApplicationSystemTestCase
  test "login page uses a single access flow" do
    visit new_user_session_path

    assert_text "Entre com seu e-mail e senha. O sistema identifica se a conta é de paciente ou profissional."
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
    assert_no_field "E-mail"
  end

  test "registration account step is framed after selecting a role" do
    visit new_user_registration_path(role: "professional")

    assert_text "Crie sua conta profissional"
    assert_text "Na próxima etapa você informa CRP, especialidades, telefone, endereço e país."
    assert_field "Nome profissional"

    visit new_user_registration_path(role: "patient")

    assert_text "Crie sua conta de paciente"
    assert_text "Na próxima etapa você informa data de nascimento, telefone, endereço e país."
    assert_field "Nome completo"
  end

  test "back links walk the signup steps in reverse" do
    visit new_user_registration_path
    click_on "Psicólogo"

    fill_in "Nome profissional", with: "Dra. Volta"
    fill_in "E-mail", with: "dra.volta@example.com"
    fill_in "Crie uma senha", with: "123456"
    fill_in "Confirme a senha", with: "123456"
    assert_no_field "Eu concordo com os termos de uso e a política de privacidade"
    click_on "Continuar cadastro"

    assert_text "Complete seu perfil"
    assert_field "Eu concordo com os termos de uso e a política de privacidade"
    click_on "Voltar"

    assert_text "Crie sua conta profissional"
    assert_field "Nome profissional", with: "Dra. Volta"
    click_on "Voltar"

    assert_text "Junte-se a nós!"
    click_on "Paciente"

    assert_text "Crie sua conta de paciente"
  end

  test "patient completes signup accepting the terms on the last step" do
    visit new_user_registration_path(role: "patient")
    fill_in "Nome completo", with: "Paciente Termos"
    fill_in "E-mail", with: "paciente.termos@example.com"
    fill_in "Crie uma senha", with: "123456"
    fill_in "Confirme a senha", with: "123456"
    click_on "Continuar cadastro"

    fill_in "Número de telefone", with: "11999990000"
    select "Brasil", from: "País de residência"
    check "Eu concordo com os termos de uso e a política de privacidade"
    click_on "Salvar e continuar"

    assert_current_path patient_root_path
    assert_equal "Paciente Termos", User.find_by!(email: "paciente.termos@example.com").patient.full_name
  end

  test "login page links to signup and back" do
    visit new_user_session_path
    click_on "Cadastre-se"

    assert_text "Junte-se a nós!"
    click_on "Entrar"

    assert_text "Bem-vindo de volta!"
  end

  test "forgot password link opens the reset page" do
    visit new_user_session_path
    click_on "Esqueceu a senha?"

    assert_field "user[email]"
    assert_current_path new_user_password_path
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
