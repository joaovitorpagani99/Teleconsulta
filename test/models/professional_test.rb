# == Schema Information
#
# Table name: professionals
#
#  id                  :bigint           not null, primary key
#  bio                 :text
#  crp                 :string           not null
#  full_name           :string           not null
#  phone               :string
#  published           :boolean          default(FALSE), not null
#  session_price_cents :integer          default(0), not null
#  specialties         :string           default(""), not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  user_id             :bigint           not null
#
# Indexes
#
#  index_professionals_on_crp        (crp) UNIQUE
#  index_professionals_on_published  (published)
#  index_professionals_on_user_id    (user_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (user_id => users.id)
#
require "test_helper"

class ProfessionalTest < ActiveSupport::TestCase
  test "is valid with the fixture data" do
    assert professionals(:juliana).valid?
  end

  test "requires crp" do
    professional = professionals(:juliana).dup
    professional.crp = nil

    assert_not professional.valid?
    assert_includes professional.errors[:crp], "nao pode ficar em branco"
  end
end
