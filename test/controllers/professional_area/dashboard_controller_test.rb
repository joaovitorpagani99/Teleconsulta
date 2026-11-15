require "test_helper"

class ProfessionalArea::DashboardControllerTest < ActionDispatch::IntegrationTest
  test "requires login" do
    get professional_root_url
    assert_redirected_to new_user_session_url
  end

  test "blocks patient" do
    sign_in users(:patient_user)

    get professional_root_url
    assert_redirected_to patient_root_url
    assert_equal "Voce nao tem permissao para acessar esta pagina.", flash[:alert]
  end

  test "lists upcoming appointments with the patient name" do
    sign_in users(:professional_user)

    get professional_root_url

    assert_response :success
    assert_select "a[href='#{professional_appointment_path(appointments(:camila_juliana))}']", text: /Camila Rocha/
    assert_match "0 sessões", response.body
    assert_select "a[href='#']", 0
  end
end
