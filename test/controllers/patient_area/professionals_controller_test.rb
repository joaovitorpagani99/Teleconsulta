require "test_helper"

class PatientArea::ProfessionalsControllerTest < ActionDispatch::IntegrationTest
  test "requires login for index" do
    get patient_professionals_url

    assert_redirected_to new_user_session_url
  end

  test "blocks professional from patient professionals area" do
    sign_in users(:professional_user)

    get patient_professionals_url

    assert_redirected_to professional_root_url
    assert_equal "Esta area e exclusiva para pacientes.", flash[:alert]
  end

  test "lists only published professionals" do
    sign_in users(:patient_user)

    get patient_professionals_url

    assert_response :success
    assert_match professionals(:juliana).full_name, response.body
    assert_no_match professionals(:marina).full_name, response.body
  end

  test "shows a published professional" do
    sign_in users(:patient_user)

    get patient_professional_url(professionals(:juliana))

    assert_response :success
    assert_match professionals(:juliana).full_name, response.body
    assert_match "Trajetoria profissional", response.body
    assert_match "Agendar consulta", response.body
    assert_match new_patient_professional_appointment_path(professionals(:juliana)), response.body
  end

  test "does not show unpublished professional" do
    sign_in users(:patient_user)

    get patient_professional_url(professionals(:marina))

    assert_response :not_found
  end

  test "filters professionals by search term" do
    sign_in users(:patient_user)

    get patient_professionals_url, params: { query: "Ansiedade" }

    assert_response :success
    assert_match professionals(:juliana).full_name, response.body
    assert_no_match professionals(:marina).full_name, response.body
  end
end
