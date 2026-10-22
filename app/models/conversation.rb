# frozen_string_literal: true

# == Schema Information
#
# Table name: conversations
#
#  id                        :bigint           not null, primary key
#  patient_last_read_at      :datetime
#  professional_last_read_at :datetime
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  patient_id                :bigint           not null
#  professional_id           :bigint           not null
#
# Indexes
#
#  index_conversations_on_patient_id                      (patient_id)
#  index_conversations_on_patient_id_and_professional_id  (patient_id,professional_id) UNIQUE
#  index_conversations_on_professional_id                 (professional_id)
#
# Foreign Keys
#
#  fk_rails_...  (patient_id => patients.id)
#  fk_rails_...  (professional_id => professionals.id)
#
class Conversation < ApplicationRecord
  belongs_to :patient
  belongs_to :professional

  has_many :messages, dependent: :destroy

  validates :patient_id, uniqueness: { scope: :professional_id }
  validate :must_have_related_appointment

  scope :with_participants, -> { includes(patient: :user, professional: :user) }

  def self.ensure_for_appointments!(appointments)
    appointments.each do |appointment|
      find_or_create_by!(patient: appointment.patient, professional: appointment.professional)
    end
  end

  def participant?(user)
    user == patient.user || user == professional.user
  end

  def counterpart_for(user)
    user == patient.user ? professional : patient
  end

  def counterpart_meta_for(user)
    counterpart = counterpart_for(user)
    return counterpart.crp if user.patient?

    details = []
    details << counterpart.location if counterpart.location.present?
    details << counterpart.associated_conditions_list.first if counterpart.respond_to?(:associated_conditions_list)
    details.compact_blank.first || "Paciente em acompanhamento"
  end

  def latest_message
    messages.max_by(&:created_at)
  end

  def unread_count_for(user)
    return 0 unless participant?(user)

    messages
      .where("created_at > ?", read_at_for(user) || Time.at(0))
      .where.not(sender_id: user.id)
      .count
  end

  def mark_read_for!(user)
    return unless participant?(user)

    timestamp = Time.current

    if user == patient.user
      update_column(:patient_last_read_at, timestamp)
    else
      update_column(:professional_last_read_at, timestamp)
    end
  end

  def latest_appointment
    @latest_appointment ||= Appointment.where(patient:, professional:).order(scheduled_at: :desc).first
  end

  def next_video_appointment
    Appointment.where(patient:, professional:)
               .active
               .session_mode_video_call
               .where("ends_at >= ?", Time.current)
               .ordered
               .first
  end

  def last_activity_at
    latest_message&.created_at || latest_appointment&.scheduled_at || updated_at
  end

  def preview_for(_user)
    return latest_message.body.truncate(58) if latest_message.present?
    return "Nenhuma mensagem ainda. Use o campo abaixo para comecar a conversa." if latest_appointment.blank?

    case latest_appointment.status.to_s
    when "pending_acceptance"
      "Solicitacao vinculada a consulta aguardando confirmacao."
    when "cancelled"
      "A ultima consulta foi cancelada, mas o historico segue aqui."
    else
      "Sessao prevista para #{I18n.l(latest_appointment.scheduled_at, format: :short)}."
    end
  end

  def participants
    [ patient.user, professional.user ]
  end

  private

  def read_at_for(user)
    user == patient.user ? patient_last_read_at : professional_last_read_at
  end

  def must_have_related_appointment
    return if Appointment.exists?(patient:, professional:)

    errors.add(:base, "precisa de uma consulta relacionada entre paciente e profissional")
  end
end
