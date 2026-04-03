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
class Professional < ApplicationRecord
  belongs_to :user
  has_many :appointments, dependent: :destroy

  AVAILABLE_SLOT_GROUPS = [
    {
      morning: [ "07:00", "11:00", "11:30" ],
      afternoon: [ "15:00", "16:00", "18:00" ],
      night: [ "20:00", "21:00", "23:00" ]
    },
    {
      morning: [ "08:00", "09:30", "10:30" ],
      afternoon: [ "14:00", "16:30", "17:30" ],
      night: [ "19:00", "20:30", "21:30" ]
    },
    {
      morning: [ "07:30", "09:00", "11:00" ],
      afternoon: [ "15:30", "17:00", "18:30" ],
      night: [ "19:30", "21:00", "22:30" ]
    }
  ].freeze

  scope :listed, -> { where(published: true) }
  scope :search_by_term, lambda { |query|
    return all if query.blank?

    term = "%#{sanitize_sql_like(query.strip)}%"
    where(
      "full_name ILIKE :term OR specialties ILIKE :term OR bio ILIKE :term",
      term: term
    )
  }

  validates :full_name, :crp, presence: true
  validates :user_id, uniqueness: true, allow_nil: true
  validates :crp, uniqueness: true

  def available_schedule_for_month(month)
    month = month.beginning_of_month
    schedule_template = AVAILABLE_SLOT_GROUPS[id.to_i % AVAILABLE_SLOT_GROUPS.length]
    booked_times = appointments.where(scheduled_at: month..month.end_of_month.end_of_day).group_by { |appointment| appointment.scheduled_at.to_date }

    available_days_for(month).each_with_index.each_with_object({}) do |(day, index), schedule|
      date = Date.new(month.year, month.month, day)
      rotated_schedule = schedule_template.transform_values { |times| times.rotate(index % times.length) }
      reserved_times = booked_times.fetch(date, []).map { |appointment| appointment.scheduled_at.strftime("%H:%M") }

      schedule[date] = rotated_schedule.transform_values do |times|
        times.reject { |time| reserved_times.include?(time) }
      end
    end
  end

  def available_times_for(date)
    available_schedule_for_month(date.beginning_of_month)[date] || empty_schedule
  end

  private

  def available_days_for(month)
    day_offset = id.to_i % 3
    [ 8, 15, 23, 24, 25, 26, 29, 30 ].map { |day| day + day_offset }.select { |day| day <= month.end_of_month.day }
  end

  def empty_schedule
    {
      morning: [],
      afternoon: [],
      night: []
    }
  end
end
