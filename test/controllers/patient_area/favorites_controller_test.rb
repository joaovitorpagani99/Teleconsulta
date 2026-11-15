require "test_helper"

class PatientArea::FavoritesControllerTest < ActionDispatch::IntegrationTest
  test "patient favorites a professional" do
    sign_in users(:patient_user)

    post patient_professional_favorite_url(professionals(:juliana))

    assert_redirected_to patient_professional_path(professionals(:juliana))
    assert_equal "Psicólogo adicionado aos seus curtidos.", flash[:notice]
    assert_includes patients(:camila).favorite_professionals, professionals(:juliana)
  end

  test "patient removes a favorite" do
    patients(:camila).favorites.create!(professional: professionals(:juliana))
    sign_in users(:patient_user)

    delete patient_professional_favorite_url(professionals(:juliana))

    assert_redirected_to patient_professional_path(professionals(:juliana))
    assert_not_includes patients(:camila).reload.favorite_professionals, professionals(:juliana)
  end

  test "professional cannot favorite" do
    sign_in users(:professional_user)

    post patient_professional_favorite_url(professionals(:helena))

    assert_redirected_to professional_root_path
    assert_empty Favorite.where(professional: professionals(:helena))
  end

  test "unpublished professional cannot be favorited" do
    professionals(:marina).update!(published: false)
    sign_in users(:patient_user)

    post patient_professional_favorite_url(professionals(:marina))

    assert_response :not_found
  end

  test "dashboard lists favorite professionals" do
    patients(:camila).favorites.create!(professional: professionals(:helena))
    sign_in users(:patient_user)

    get patient_root_url

    assert_match "Meus psicólogos curtidos", response.body
    assert_match professionals(:helena).full_name, response.body
  end

  test "profile page shows the favorited state" do
    patients(:camila).favorites.create!(professional: professionals(:juliana))
    sign_in users(:patient_user)

    get patient_professional_url(professionals(:juliana))

    assert_match "Curtido", response.body
  end
end
