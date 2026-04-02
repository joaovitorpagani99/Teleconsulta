require "application_system_test_case"

class AuthFlowTest < ApplicationSystemTestCase
  test "patient is blocked from professional area" do
    login_as users(:patient_user), scope: :user

    visit professional_root_path
    assert_text "Esta area e exclusiva para profissionais."
  end

  test "professional is blocked from patient area" do
    login_as users(:professional_user), scope: :user

    visit patient_root_path
    assert_text "Esta area e exclusiva para pacientes."
  end
end
