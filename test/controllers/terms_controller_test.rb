require "test_helper"

class TermsControllerTest < ActionDispatch::IntegrationTest
  test "terms of use are public" do
    get terms_url

    assert_response :success
    assert_select "h1", "Termos de Uso"
    assert_match "CVV (188)", response.body
  end

  test "terms of use live at /termos" do
    assert_equal "/termos", terms_path
  end
end
