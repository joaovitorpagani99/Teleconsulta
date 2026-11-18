# == Schema Information
#
# Table name: appointments
#
#  id              :bigint           not null, primary key
#  cancelled_at    :datetime
#  ends_at         :datetime         not null
#  scheduled_at    :datetime         not null
#  session_mode    :integer          default("video_call"), not null
#  status          :integer          default("pending_acceptance"), not null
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
  enum :status, { scheduled: 0, cancelled: 1, pending_acceptance: 2 }, prefix: true

  scope :scheduled, -> { where(status: :scheduled) }
  scope :pending_acceptance, -> { where(status: :pending_acceptance) }
  scope :active, -> { where(status: [ :scheduled, :pending_acceptance ]) }
  scope :upcoming, -> { where("scheduled_at >= ?", Time.current) }
  scope :ordered, -> { order(:scheduled_at) }
  scope :completed, -> { scheduled.where("ends_at <= ?", Time.current) }
  scope :overlapping, ->(starts_at, ends_at) { where("scheduled_at < ? AND ends_at > ?", ends_at, starts_at) }

  validates :scheduled_at, :ends_at, presence: true
  validates :session_mode, :status, presence: true
  validate :scheduled_at_must_be_in_the_future
  validate :ends_at_must_be_after_scheduled_at
  validate :does_not_overlap_for_professional

  after_commit :refresh_participants_appointments, on: %i[create update]

  def self.session_mode_options
    session_modes.keys.map { |mode| [ I18n.t("appointments.session_modes.#{mode}"), mode ] }
  end

  def ended?
    ends_at.present? && ends_at <= Time.current
  end

  def historical?
    status_cancelled? || ended?
  end

  def display_status
    return status unless ended?
    return "completed" if status_scheduled?
    return "expired" if status_pending_acceptance?

    status
  end

  def video_room_accessible?
    session_mode_video_call? && !historical?
  end

  def video_room_participant?(user)
    user == patient.user || user == professional.user
  end

  private

  def refresh_participants_appointments
    [ patient.user, professional.user ].each do |participant|
      broadcast_refresh_to(participant, :appointments)
    end
  end

  def scheduled_at_must_be_in_the_future
    return if scheduled_at.blank? || scheduled_at.future?

    errors.add(:scheduled_at, :in_the_past)
  end

  def ends_at_must_be_after_scheduled_at
    return if scheduled_at.blank? || ends_at.blank?
    return if ends_at > scheduled_at

    errors.add(:ends_at, :after_start)
  end

  def does_not_overlap_for_professional
    return if professional.blank? || scheduled_at.blank? || ends_at.blank? || status_cancelled?

    overlapping_scope = professional.appointments.active.overlapping(scheduled_at, ends_at)
    overlapping_scope = overlapping_scope.where.not(id: id) if persisted?
    return unless overlapping_scope.exists?

    errors.add(:scheduled_at, :overlaps_professional_appointment)
  end
end
