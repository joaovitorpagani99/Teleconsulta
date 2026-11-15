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
              full_name: "Novo Paciente",
              phone: "11999990000",
              birth_date: "1990-01-01"
            }
          }
        }
      end
    end

    assert_redirected_to patient_root_url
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
              full_name: "Nova Profissional",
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
end
