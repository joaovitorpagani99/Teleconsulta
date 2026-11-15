# == Schema Information
#
# Table name: patients
#
#  id                     :bigint           not null, primary key
#  associated_conditions  :string           default(""), not null
#  bio                    :text
#  birth_date             :date
#  country                :string
#  full_name              :string           not null
#  location               :string
#  needs_specialized_care :boolean          default(FALSE), not null
#  phone                  :string
#  phone_country_code     :string           default("+55"), not null
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  user_id                :bigint           not null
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
end
