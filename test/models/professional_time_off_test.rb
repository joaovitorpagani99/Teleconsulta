# == Schema Information
#
# Table name: professional_time_offs
#
#  id              :bigint           not null, primary key
#  ends_at         :datetime         not null
#  kind            :integer          default("personal"), not null
#  notes           :string
#  starts_at       :datetime         not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  professional_id :bigint           not null
#
# Indexes
#
#  index_professional_time_offs_on_professional_and_range  (professional_id,starts_at,ends_at)
#  index_professional_time_offs_on_professional_id         (professional_id)
#
# Foreign Keys
#
#  fk_rails_...  (professional_id => professionals.id)
#
require "test_helper"

class ProfessionalTimeOffTest < ActiveSupport::TestCase
  test "fixture is valid" do
    assert professional_time_offs(:juliana_blocked_slot).valid?
  end

  test "requires end after start" do
    starts_at = Time.current + 2.days
    time_off = ProfessionalTimeOff.new(
      professional: professionals(:juliana),
      starts_at: starts_at,
      ends_at: starts_at,
      kind: :blocked
    )

    assert_not time_off.valid?
    assert_includes time_off.errors[:ends_at], "deve ser maior que o início do bloqueio"
  end
end
