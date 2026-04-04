# == Schema Information
#
# Table name: professionals
#
#  id                  :bigint           not null, primary key
#  audiences           :string           default(""), not null
#  bio                 :text
#  crp                 :string           not null
#  full_name           :string           not null
#  gender              :string           default(""), not null
#  location            :string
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
#  index_professionals_on_gender     (gender)
#  index_professionals_on_published  (published)
#  index_professionals_on_user_id    (user_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (user_id => users.id)
#
class Professional < ApplicationRecord
  GENDER_OPTIONS = [
    [ "Feminino", "female" ],
    [ "Masculino", "male" ]
  ].freeze

  AUDIENCE_OPTIONS = [
    "Adultos",
    "Adolescentes",
    "Criancas",
    "Idosos",
    "Casais"
  ].freeze

  belongs_to :user
  has_many :appointments, dependent: :destroy
  has_many :conversations, dependent: :destroy
  has_many :professional_schedules, dependent: :destroy
  has_many :professional_time_offs, dependent: :destroy

  scope :listed, -> { where(published: true) }

  validates :full_name, :crp, presence: true
  validates :user_id, uniqueness: true, allow_nil: true
  validates :crp, uniqueness: true

  def self.ransackable_attributes(_auth_object = nil)
    %w[audiences bio full_name gender id session_price_cents specialties]
  end

  def self.ransackable_associations(_auth_object = nil)
    []
  end

  def self.specialty_filter_options
    listed.pluck(:specialties)
          .flat_map { |value| value.to_s.split(",") }
          .map(&:strip)
          .reject(&:blank?)
          .uniq
          .sort
  end

  def self.gender_options
    GENDER_OPTIONS
  end

  def available_schedule_for_month(month, excluded_appointment: nil)
    Schedules::BuildAvailability.call(
      professional: self,
      month: month,
      excluded_appointment: excluded_appointment
    ).slots_by_date
  end

  def available_times_for(date, excluded_appointment: nil)
    available_schedule_for_month(date.beginning_of_month, excluded_appointment: excluded_appointment)[date] || empty_schedule
  end

  def schedule_for(date)
    professional_schedules.active.find_by(weekday: date.wday)
  end

  def audience_list
    audiences.to_s.split(",").map(&:strip).reject(&:blank?)
  end

  def specialty_list
    specialties.to_s.split(",").map(&:strip).reject(&:blank?)
  end

  def gender_label
    GENDER_OPTIONS.to_h.invert.fetch(gender, nil)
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
