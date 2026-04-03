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

  test "returns available schedule for the requested month" do
    schedule = professionals(:juliana).available_schedule_for_month(Date.current.beginning_of_month)

    assert schedule.present?
    assert schedule.keys.all? { |date| date.month == Date.current.month }
    assert schedule.values.all? { |times| times.keys.sort == %i[afternoon morning night] }
  end

  test "returns available times for a specific date" do
    professional = professionals(:juliana)
    selected_date = professional.available_schedule_for_month(Date.current.beginning_of_month).keys.sort.first

    available_times = professional.available_times_for(selected_date)

    assert available_times[:morning].present?
    assert available_times[:afternoon].present?
    assert available_times[:night].present?
  end

  test "removes booked times from availability" do
    professional = professionals(:juliana)
    booked_time = appointments(:camila_juliana).scheduled_at.strftime("%H:%M")

    available_times = professional.available_times_for(appointments(:camila_juliana).scheduled_at.to_date)

    assert_not_includes available_times.values.flatten, booked_time
  end
end
