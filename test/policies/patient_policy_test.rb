require "test_helper"

class PatientPolicyTest < ActiveSupport::TestCase
  test "patient manages the own profile" do
    assert PatientPolicy.new(users(:patient_user), patients(:camila)).profile?
  end

  test "patient cannot manage another profile" do
    assert_not PatientPolicy.new(users(:patient_user_two), patients(:camila)).profile?
  end
end
