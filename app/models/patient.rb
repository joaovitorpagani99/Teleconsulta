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
class Patient < ApplicationRecord
  CONDITION_OPTIONS = [
    "Ansiedade",
    "Autoestima",
    "Acompanhamento",
    "Estresse",
    "Autismo",
    "Relacionamentos"
  ].freeze

  belongs_to :user
  has_many :appointments, dependent: :destroy
  has_many :conversations, dependent: :destroy
  has_many :favorites, dependent: :destroy
  has_many :favorite_professionals, through: :favorites, source: :professional

  has_one_attached :photo do |attachable|
    attachable.variant :thumb, resize_to_fill: [ 256, 256 ]
  end

  validates :full_name, presence: true
  validates :photo, photo: true
  validates :country, inclusion: { in: ContactOptions.country_names }, allow_blank: true
  validates :phone_country_code, inclusion: { in: ContactOptions::COUNTRIES.map(&:last) }
  validates :user_id, uniqueness: true, allow_nil: true

  def associated_conditions_list
    associated_conditions.to_s.split(",").map(&:strip).reject(&:blank?)
  end

  def formatted_phone
    return if phone.blank?

    "#{phone_country_code} #{phone}"
  end
end
