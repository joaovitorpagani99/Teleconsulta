# == Schema Information
#
# Table name: appointments
#
#  id              :bigint           not null, primary key
#  scheduled_at    :datetime         not null
#  session_mode    :integer          default("video_call"), not null
#  status          :integer          default("scheduled"), not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  patient_id      :bigint           not null
#  professional_id :bigint           not null
#
# Indexes
#
#  index_appointments_on_patient_id                        (patient_id)
#  index_appointments_on_patient_id_and_scheduled_at       (patient_id,scheduled_at)
#  index_appointments_on_professional_id                   (professional_id)
#  index_appointments_on_professional_id_and_scheduled_at  (professional_id,scheduled_at) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (patient_id => patients.id)
#  fk_rails_...  (professional_id => professionals.id)
#
class Appointment < ApplicationRecord
  belongs_to :patient
  belongs_to :professional

  enum :session_mode, { video_call: 0, phone_call: 1 }, prefix: true
  enum :status, { scheduled: 0, cancelled: 1 }, prefix: true

  scope :upcoming, -> { where("scheduled_at >= ?", Time.current) }
  scope :ordered, -> { order(:scheduled_at) }

  validates :scheduled_at, presence: true, uniqueness: { scope: :professional_id }
  validates :session_mode, :status, presence: true
  validate :scheduled_at_must_be_in_the_future

  def self.session_mode_options
    [
      [ "Ligacao de video", "video_call" ],
      [ "Ligacao Telefonica", "phone_call" ]
    ]
  end

  private

  def scheduled_at_must_be_in_the_future
    return if scheduled_at.blank? || scheduled_at.future?

    errors.add(:scheduled_at, "deve ser no futuro")
  end
end
