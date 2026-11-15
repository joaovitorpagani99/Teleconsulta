# == Schema Information
#
# Table name: professionals
#
#  id                  :bigint           not null, primary key
#  audiences           :string           default(""), not null
#  bio                 :text
#  country             :string
#  crp                 :string           not null
#  full_name           :string           not null
#  gender              :string           default(""), not null
#  location            :string
#  phone               :string
#  phone_country_code  :string           default("+55"), not null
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
#  index_professionals_on_gender     (gender)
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

    assert_equal %i[morning afternoon night], available_times.keys
    assert available_times.values.flatten.present?
    assert_equal [], available_times[:night]
  end

  test "removes booked times from availability" do
    professional = professionals(:juliana)
    booked_time = appointments(:camila_juliana).scheduled_at.strftime("%H:%M")

    available_times = professional.available_times_for(appointments(:camila_juliana).scheduled_at.to_date)

    assert_not_includes available_times.values.flatten, booked_time
  end

  test "removes blocked times from availability" do
    professional = professionals(:juliana)
    blocked_time = professional_time_offs(:juliana_blocked_slot).starts_at.strftime("%H:%M")

    available_times = professional.available_times_for(professional_time_offs(:juliana_blocked_slot).starts_at.to_date)

    assert_not_includes available_times.values.flatten, blocked_time
  end
end
