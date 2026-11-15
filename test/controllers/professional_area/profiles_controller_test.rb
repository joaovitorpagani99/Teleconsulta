require "test_helper"

class ProfessionalArea::ProfilesControllerTest < ActionDispatch::IntegrationTest
  test "requires login for professional profile" do
    get professional_profile_url

    assert_redirected_to new_user_session_url
  end

  test "shows professional profile" do
    sign_in users(:professional_user)

    get professional_profile_url

    assert_response :success
    assert_match "Consultas com meus pacientes", response.body
    assert_match "Meus pacientes", response.body
    assert_match "Editar Perfil", response.body
    assert_select "a[href='#{professional_messages_path(conversation_id: conversations(:camila_juliana).id)}']", text: "Mensagem"
    assert_select "a[href='#']", 0
  end

  test "shows professional profile edit page" do
    sign_in users(:professional_user)

    get edit_professional_profile_url

    assert_response :success
    assert_match "Salvar Alteracoes", response.body
    assert_match "Publicos atendidos", response.body
  end

  test "updates professional profile" do
    sign_in users(:professional_user)

    patch professional_profile_url, params: {
      user: {
        full_name: "Dra. Juliana Prado Atualizada",
        email: "juliana.atualizada@example.com",
        professional_attributes: {
          phone: "11922223333",
          bio: "Nova biografia profissional.",
          location: "Brasilia, DF",
          crp: professionals(:juliana).crp,
          specialties: "Ansiedade, Carreira, Autoestima",
          audiences: [ "Adultos", "Casais" ],
          session_price_cents: 23000
        }
      }
    }

    assert_redirected_to professional_profile_url
    assert_equal "Perfil atualizado com sucesso.", flash[:notice]

    user = users(:professional_user).reload
    professional = professionals(:juliana).reload

    assert_equal "Dra. Juliana Prado Atualizada", user.full_name
    assert_equal "juliana.atualizada@example.com", user.email
    assert_equal "Dra. Juliana Prado Atualizada", professional.full_name
    assert_equal "11922223333", professional.phone
    assert_equal "Nova biografia profissional.", professional.bio
    assert_equal "Brasilia, DF", professional.location
    assert_equal "Ansiedade, Carreira, Autoestima", professional.specialties
    assert_equal "Adultos, Casais", professional.audiences
    assert_equal 23_000, professional.session_price_cents
  end

  test "uploads a profile photo" do
    sign_in users(:professional_user)

    patch professional_profile_url, params: {
      user: {
        full_name: users(:professional_user).full_name,
        professional_attributes: { photo: fixture_file_upload("avatar.png", "image/png") }
      }
    }

    assert_redirected_to professional_profile_path
    assert professionals(:juliana).reload.photo.attached?
  end

  test "rejects a file that is not an image and shows the edit page again" do
    sign_in users(:professional_user)

    patch professional_profile_url, params: {
      user: {
        full_name: users(:professional_user).full_name,
        professional_attributes: { id: professionals(:juliana).id, photo: fixture_file_upload("notes.txt", "text/plain") }
      }
    }

    assert_response :unprocessable_entity
    assert_select "body", /JPG, PNG ou WEBP/
    assert_not professionals(:juliana).reload.photo.attached?
  end

  test "saves the social network links" do
    sign_in users(:professional_user)

    patch professional_profile_url, params: {
      user: {
        full_name: users(:professional_user).full_name,
        professional_attributes: { instagram_url: "https://instagram.com/juliana", linkedin_url: "https://linkedin.com/in/juliana" }
      }
    }

    assert_redirected_to professional_profile_url
    assert_equal "https://instagram.com/juliana", professionals(:juliana).reload.instagram_url
    assert_equal "https://linkedin.com/in/juliana", professionals(:juliana).linkedin_url
  end

  test "rejects a social network link that is not an address" do
    sign_in users(:professional_user)

    patch professional_profile_url, params: {
      user: { full_name: users(:professional_user).full_name, professional_attributes: { instagram_url: "@juliana" } }
    }

    assert_response :unprocessable_entity
    assert_match "deve ser um endereço começando com https://", response.body
    assert_nil professionals(:juliana).reload.instagram_url
  end
end
