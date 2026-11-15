require "test_helper"

class ProfessionalPolicyTest < ActiveSupport::TestCase
  test "professional manages the own profile" do
    assert ProfessionalPolicy.new(users(:professional_user), professionals(:juliana)).profile?
  end

  test "professional cannot manage another profile" do
    assert_not ProfessionalPolicy.new(users(:professional_user_two), professionals(:juliana)).profile?
  end

  test "scope hides unpublished professionals" do
    professionals(:marina).update!(published: false)

    professionals = ProfessionalPolicy::Scope.new(users(:patient_user), Professional).resolve

    assert_includes professionals, professionals(:juliana)
    assert_not_includes professionals, professionals(:marina)
  end
end
