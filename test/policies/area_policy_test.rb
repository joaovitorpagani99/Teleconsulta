require "test_helper"

class AreaPolicyTest < ActiveSupport::TestCase
  test "patient accesses the patient area" do
    assert PatientAreaPolicy.new(users(:patient_user), :patient_area).access?
  end

  test "professional does not access the patient area" do
    assert_not PatientAreaPolicy.new(users(:professional_user), :patient_area).access?
  end

  test "professional accesses the professional area" do
    assert ProfessionalAreaPolicy.new(users(:professional_user), :professional_area).access?
  end

  test "patient does not access the professional area" do
    assert_not ProfessionalAreaPolicy.new(users(:patient_user), :professional_area).access?
  end
end
