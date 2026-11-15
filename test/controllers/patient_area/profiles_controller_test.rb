require "test_helper"

class PatientArea::ProfilesControllerTest < ActionDispatch::IntegrationTest
  test "requires login for patient profile" do
    get patient_profile_url

    assert_redirected_to new_user_session_url
  end

  test "shows patient profile" do
    sign_in users(:patient_user)

    get patient_profile_url

    assert_response :success
    assert_match "Minhas consultas agendadas", response.body
    assert_match "Meus psicologos", response.body
    assert_match "Editar Perfil", response.body
    assert_select "a[href='#{patient_messages_path(conversation_id: conversations(:camila_juliana).id)}']", text: "Mensagem"
    assert_select "a[href='#']", 0
  end

  test "shows patient profile edit page" do
    sign_in users(:patient_user)

    get edit_patient_profile_url

    assert_response :success
    assert_match "Salvar Alteracoes", response.body
    assert_match "Objetivos terapêuticos", response.body
  end

  test "updates patient profile" do
    sign_in users(:patient_user)

    patch patient_profile_url, params: {
      user: {
        full_name: "Camila Rocha Atualizada",
        email: "camila.atualizada@example.com",
        patient_attributes: {
          phone: "11900001111",
          bio: "Nova biografia da paciente.",
          location: "Goiania, GO",
          needs_specialized_care: "true",
          associated_conditions: [ "Ansiedade", "Autismo" ]
        }
      }
    }

    assert_redirected_to patient_profile_url
    assert_equal "Perfil atualizado com sucesso.", flash[:notice]

    user = users(:patient_user).reload
    patient = patients(:camila).reload

    assert_equal "Camila Rocha Atualizada", user.full_name
    assert_equal "camila.atualizada@example.com", user.email
    assert_equal "Camila Rocha Atualizada", patient.full_name
    assert_equal "11900001111", patient.phone
    assert_equal "Nova biografia da paciente.", patient.bio
    assert_equal "Goiania, GO", patient.location
    assert patient.needs_specialized_care?
    assert_equal "Ansiedade, Autismo", patient.associated_conditions
  end

  test "uploads a profile photo" do
    sign_in users(:patient_user)

    patch patient_profile_url, params: {
      user: {
        full_name: users(:patient_user).full_name,
        patient_attributes: { photo: fixture_file_upload("avatar.png", "image/png") }
      }
    }

    assert_redirected_to patient_profile_path
    assert patients(:camila).reload.photo.attached?
  end

  test "rejects a file that is not an image and shows the edit page again" do
    sign_in users(:patient_user)

    patch patient_profile_url, params: {
      user: {
        full_name: users(:patient_user).full_name,
        patient_attributes: { id: patients(:camila).id, photo: fixture_file_upload("notes.txt", "text/plain") }
      }
    }

    assert_response :unprocessable_entity
    assert_select "body", /JPG, PNG ou WEBP/
    assert_not patients(:camila).reload.photo.attached?
  end
end
