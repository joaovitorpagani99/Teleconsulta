# == Schema Information
#
# Table name: patients
#
#  id         :bigint           not null, primary key
#  birth_date :date
#  full_name  :string           not null
#  phone      :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  user_id    :bigint           not null
#
# Indexes
#
#  index_patients_on_user_id  (user_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (user_id => users.id)
#
require "test_helper"

class PatientTest < ActiveSupport::TestCase
  test "is valid with the fixture data" do
    assert patients(:camila).valid?
  end

  test "requires full name" do
    patient = patients(:camila).dup
    patient.full_name = nil

    assert_not patient.valid?
    assert_includes patient.errors[:full_name], "nao pode ficar em branco"
  end
end
