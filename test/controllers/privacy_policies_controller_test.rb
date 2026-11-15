require "test_helper"

class PrivacyPoliciesControllerTest < ActionDispatch::IntegrationTest
  test "privacy policy is public" do
    get privacy_policy_url

    assert_response :success
    assert_select "h1", "Política de Privacidade"
    assert_match "Login com Google", response.body
  end

  test "privacy policy lives at /privacidade" do
    assert_equal "/privacidade", privacy_policy_path
  end
end
