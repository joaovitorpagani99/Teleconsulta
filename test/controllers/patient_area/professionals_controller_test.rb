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
    assert_equal "Voce nao tem permissao para acessar esta pagina.", flash[:alert]
  end

  test "lists only published professionals" do
    sign_in users(:patient_user)

    get patient_professionals_url

    assert_response :success
    assert_match professionals(:juliana).full_name, response.body
    assert_no_match professionals(:marina).full_name, response.body
    assert_match 'data-turbo-frame="_top"', response.body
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

    get patient_professionals_url, params: { q: { full_name_or_specialties_or_bio_i_cont: "Ansiedade" } }

    assert_response :success
    assert_match professionals(:juliana).full_name, response.body
    assert_no_match professionals(:marina).full_name, response.body
  end

  test "filters professionals by specialty" do
    sign_in users(:patient_user)

    get patient_professionals_url, params: { q: { specialties_or_bio_i_cont: "Neuropsicologia" } }

    assert_response :success
    assert_match professionals(:helena).full_name, response.body
    assert_no_match professionals(:juliana).full_name, response.body
  end

  test "filters professionals by gender" do
    sign_in users(:patient_user)

    get patient_professionals_url, params: { q: { gender_in: [ "male" ] } }

    assert_response :success
    assert_match professionals(:thiago).full_name, response.body
    assert_no_match professionals(:juliana).full_name, response.body
  end

  test "filters professionals by audiences" do
    sign_in users(:patient_user)

    get patient_professionals_url, params: { q: { audiences_i_cont_any: [ "Criancas" ] } }

    assert_response :success
    assert_match professionals(:beatriz).full_name, response.body
    assert_no_match professionals(:juliana).full_name, response.body
  end

  test "filters professionals by price ceiling" do
    sign_in users(:patient_user)

    get patient_professionals_url, params: { q: { session_price_cents_lteq: 18_000 } }

    assert_response :success
    assert_match professionals(:juliana).full_name, response.body
    assert_no_match professionals(:helena).full_name, response.body
  end

  test "updates professionals list with turbo stream when applying filters" do
    sign_in users(:patient_user)

    get patient_professionals_url(format: :turbo_stream),
        params: { q: { specialties_or_bio_i_cont: "Neuropsicologia" } }

    assert_response :success
    assert_equal "text/vnd.turbo-stream.html; charset=utf-8", response.media_type + "; charset=utf-8"
    assert_match "professionals-search-results", response.body
    assert_match "flash_messages", response.body
    assert_match(/profissionais? encontrados? com os filtros aplicados\./, response.body)
  end

  test "shows turbo feedback when filters return no professionals" do
    sign_in users(:patient_user)

    get patient_professionals_url(format: :turbo_stream),
        params: { q: { specialties_or_bio_i_cont: "Nao existe" } }

    assert_response :success
    assert_match "Nenhum profissional encontrado com os filtros aplicados.", response.body
  end

  test "shows the social network links of the professional" do
    professionals(:juliana).update!(instagram_url: "https://instagram.com/juliana")
    sign_in users(:patient_user)

    get patient_professional_url(professionals(:juliana))

    assert_select "a[href='https://instagram.com/juliana'][target='_blank']", text: /Instagram/
    assert_select "a[aria-label='LinkedIn']", 0
  end

  test "filters the listing by liked professionals" do
    patients(:camila).favorites.create!(professional: professionals(:helena))
    sign_in users(:patient_user)

    get patient_professionals_url, params: { q: { favorited: "1" } }

    assert_select "##{ActionView::RecordIdentifier.dom_id(professionals(:helena))}", text: /Curtido/
    assert_select "##{ActionView::RecordIdentifier.dom_id(professionals(:juliana))}", 0
    assert_select "input#q_favorited[checked]", 1
  end
end
