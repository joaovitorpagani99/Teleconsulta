# == Schema Information
#
# Table name: users
#
#  id                     :bigint           not null, primary key
#  email                  :string           default(""), not null
#  encrypted_password     :string           default(""), not null
#  full_name              :string
#  remember_created_at    :datetime
#  reset_password_sent_at :datetime
#  reset_password_token   :string
#  role                   :integer
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#
# Indexes
#
#  index_users_on_email                 (email) UNIQUE
#  index_users_on_reset_password_token  (reset_password_token) UNIQUE
#
class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  has_one :patient, dependent: :destroy
  has_one :professional, dependent: :destroy

  enum :role, { patient: 0, professional: 1 }, validate: true

  normalizes :email, with: ->(value) { value.to_s.strip.downcase }

  accepts_nested_attributes_for :patient
  accepts_nested_attributes_for :professional

  validates :full_name, presence: true


  after_initialize :build_default_profile, if: :new_record?

  def patient?
    patient.present?
  end

  def professional?
    professional.present?
  end

  private

  def build_default_profile
    build_patient unless patient
    build_professional unless professional
  end
end
