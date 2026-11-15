require "test_helper"

class Users::RegistrationsControllerTest < ActionDispatch::IntegrationTest
  test "sign up page loads" do
    get new_user_registration_url
    assert_response :success
  end

  test "profile step redirects back when session is missing" do
    get profile_users_registration_url
    assert_redirected_to new_user_registration_url
  end

  test "account step rejects duplicate email" do
    post account_users_registration_url, params: {
      user: {
        role: "patient",
        full_name: "Novo Usuario",
        email: users(:patient_user).email,
        password: "123456",
        password_confirmation: "123456"
      }
    }

    assert_response :unprocessable_content
  end

  test "patient wizard flow creates user and redirects to patient dashboard" do
    email = "novo.paciente@example.com"

    post account_users_registration_url, params: {
      user: {
        role: "patient",
        full_name: "Novo Paciente",
        email: email,
        password: "123456",
        password_confirmation: "123456"
      }
    }
    assert_redirected_to profile_users_registration_url

    get profile_users_registration_url
    assert_response :success

    assert_difference("User.count", +1) do
      assert_difference("Patient.count", +1) do
        post user_registration_url, params: {
          user: {
            patient_attributes: {
              phone: "11999990000",
              birth_date: "1990-01-01"
            }
          }
        }
      end
    end

    assert_redirected_to patient_root_url
  end

  test "professional signup stores the audiences served" do
    post account_users_registration_url, params: {
      user: { role: "professional", full_name: "Nova Profissional", email: "publicos@example.com", password: "123456", password_confirmation: "123456" }
    }
    get profile_users_registration_url
    assert_select "input[type='checkbox'][name='user[professional_attributes][audiences][]'][value='Adolescentes']", 1

    post user_registration_url, params: {
      user: { professional_attributes: { phone: "11999998888", crp: "CRP 00/000111", specialties: "TCC", audiences: [ "Adultos", "Adolescentes" ] } }
    }

    assert_equal [ "Adultos", "Adolescentes" ], User.find_by!(email: "publicos@example.com").professional.audience_list
  end

  test "professional wizard flow creates user and redirects to professional dashboard" do
    email = "novo.profissional@example.com"

    post account_users_registration_url, params: {
      user: {
        role: "professional",
        full_name: "Nova Profissional",
        email: email,
        password: "123456",
        password_confirmation: "123456"
      }
    }
    assert_redirected_to profile_users_registration_url

    get profile_users_registration_url
    assert_response :success

    assert_difference("User.count", +1) do
      assert_difference("Professional.count", +1) do
        post user_registration_url, params: {
          user: {
            professional_attributes: {
              phone: "11999998888",
              crp: "CRP 00/000000",
              specialties: "TCC"
            }
          }
        }
      end
    end

    assert_redirected_to professional_root_url

    sign_out User.find_by!(email: email)
    sign_in users(:patient_user)
    get patient_professionals_url

    assert_response :success
    assert_match "Nova Profissional", response.body
  end

  test "patient wizard stores phone country code, address and country" do
    post account_users_registration_url, params: {
      user: { role: "patient", full_name: "Paciente Contato", email: "contato@example.com", password: "123456", password_confirmation: "123456" }
    }

    post user_registration_url, params: {
      user: {
        patient_attributes: {
          phone_country_code: "+351",
          phone: "912345678",
          location: "Rua das Flores, 10, Lisboa",
          country: "Portugal"
        }
      }
    }

    patient = User.find_by!(email: "contato@example.com").patient
    assert_equal "+351 912345678", patient.formatted_phone
    assert_equal "Rua das Flores, 10, Lisboa", patient.location
    assert_equal "Portugal", patient.country
  end

  test "profile step shows the contact fields" do
    post account_users_registration_url, params: {
      user: { role: "patient", full_name: "Paciente Tela", email: "tela@example.com", password: "123456", password_confirmation: "123456" }
    }

    get profile_users_registration_url

    assert_select "select[name='user[patient_attributes][phone_country_code]']"
    assert_select "input[name='user[patient_attributes][location]']"
    assert_select "select[name='user[patient_attributes][country]']"
    assert_select "input[name='user[patient_attributes][full_name]']", 0
  end

  test "profile step asks to accept the terms with links to both documents" do
    post account_users_registration_url, params: {
      user: { role: "patient", full_name: "Aceite Termos", email: "aceite.termos@example.com", password: "123456", password_confirmation: "123456" }
    }

    get profile_users_registration_url

    assert_select "input#accept_terms[required]"
    assert_select "a[href=?][target=_blank]", terms_path
    assert_select "a[href=?][target=_blank]", privacy_policy_path
  end

  test "profile name comes from the account step" do
    post account_users_registration_url, params: {
      user: { role: "professional", full_name: "Dra. Nome Unico", email: "nome.unico@example.com", password: "123456", password_confirmation: "123456" }
    }

    post user_registration_url, params: {
      user: { professional_attributes: { crp: "CRP 06/999111", specialties: "Ansiedade" } }
    }

    assert_equal "Dra. Nome Unico", User.find_by!(email: "nome.unico@example.com").professional.full_name
  end

  test "sign up without role shows the account type choice even after the account step" do
    post account_users_registration_url, params: {
      user: { role: "professional", full_name: "Volta Escolha", email: "volta.escolha@example.com", password: "123456", password_confirmation: "123456" }
    }

    get new_user_registration_url

    assert_select "a[href=?]", new_user_registration_path(role: "patient")
    assert_select "a[href=?]", new_user_registration_path(role: "professional")
    assert_select "input[name='user[full_name]']", 0
  end

  test "sign up uses the role from the url instead of the one in the session" do
    post account_users_registration_url, params: {
      user: { role: "professional", full_name: "Troca Papel", email: "troca.papel@example.com", password: "123456", password_confirmation: "123456" }
    }

    get new_user_registration_url(role: "patient")

    assert_select "h1", "Crie sua conta de paciente"
    assert_select "input[name='user[role]'][value='patient']"
  end

  test "going back to the account step keeps name and email typed before" do
    post account_users_registration_url, params: {
      user: { role: "patient", full_name: "Nome Guardado", email: "guardado@example.com", password: "123456", password_confirmation: "123456" }
    }

    get new_user_registration_url(role: "patient")

    assert_select "input[name='user[full_name]'][value='Nome Guardado']"
    assert_select "input[name='user[email]'][value='guardado@example.com']"
  end

  test "account step shows the validation errors" do
    post account_users_registration_url, params: {
      user: { role: "patient", full_name: "Sem Email", email: "", password: "123456", password_confirmation: "123456" }
    }

    assert_response :unprocessable_content
    assert_select "[role=alert]", "Email não pode ficar em branco"
  end

  test "profile step back link returns to the account step of the chosen role" do
    post account_users_registration_url, params: {
      user: { role: "professional", full_name: "Volta Etapa", email: "volta.etapa@example.com", password: "123456", password_confirmation: "123456" }
    }

    get profile_users_registration_url

    assert_select "a[href=?]", new_user_registration_path(role: "professional"), text: /Voltar/
  end
end
