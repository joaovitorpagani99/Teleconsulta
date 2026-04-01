require "test_helper"

class RoleAccessTest < ActionDispatch::IntegrationTest
  test "patient area requires authentication" do
    get patient_root_url
    assert_redirected_to new_user_session_url
  end

  test "professional area requires authentication" do
    get professional_root_url
    assert_redirected_to new_user_session_url
  end

  test "patient can access patient area" do
    sign_in users(:patient_user)

    get patient_root_url
    assert_response :success
  end

  test "professional can access professional area" do
    sign_in users(:professional_user)

    get professional_root_url
    assert_response :success
  end

  test "patient is blocked from professional area and redirected to their dashboard" do
    sign_in users(:patient_user)

    get professional_root_url
    assert_redirected_to dashboard_url
    assert_equal "Voce nao tem permissao para acessar esta area.", flash[:alert]

    follow_redirect!
    assert_redirected_to patient_root_url
  end

  test "professional is blocked from patient area and redirected to their dashboard" do
    sign_in users(:professional_user)

    get patient_root_url
    assert_redirected_to dashboard_url
    assert_equal "Voce nao tem permissao para acessar esta area.", flash[:alert]

    follow_redirect!
    assert_redirected_to professional_root_url
  end
end

