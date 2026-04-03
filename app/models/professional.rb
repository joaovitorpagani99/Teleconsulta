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
  has_many :professional_schedules, dependent: :destroy
  has_many :professional_time_offs, dependent: :destroy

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
    Schedules::BuildAvailability.call(professional: self, month: month).slots_by_date
  end

  def available_times_for(date)
    available_schedule_for_month(date.beginning_of_month)[date] || empty_schedule
  end

  def schedule_for(date)
    professional_schedules.active.find_by(weekday: date.wday)
  end

  private

  def empty_schedule
    {
      morning: [],
      afternoon: [],
      night: []
    }
  end
end
