# frozen_string_literal: true

module Messages
  class Inbox
    Conversation = Data.define(
      :id,
      :counterpart_name,
      :counterpart_meta,
      :role_badge,
      :preview,
      :activity_label,
      :unread_count,
      :avatar_tone,
      :messages
    )

    MessageEntry = Data.define(
      :id,
      :body,
      :outbound,
      :timestamp,
      :meta
    )

    attr_reader :conversations, :selected_conversation

    def self.for_patient(patient:, query: nil, selected_conversation_id: nil)
      new(
        appointments: patient.appointments.includes(:professional).ordered,
        perspective: :patient,
        query: query,
        selected_conversation_id: selected_conversation_id
      )
    end

    def self.for_professional(professional:, query: nil, selected_conversation_id: nil)
      new(
        appointments: professional.appointments.includes(patient: :user).ordered,
        perspective: :professional,
        query: query,
        selected_conversation_id: selected_conversation_id
      )
    end

    def initialize(appointments:, perspective:, query:, selected_conversation_id:)
      @appointments = appointments.to_a
      @perspective = perspective
      @query = query.to_s.strip
      @selected_conversation_id = selected_conversation_id.to_s

      built_conversations = build_conversations
      @conversations = filter_conversations(built_conversations)
      @selected_conversation = select_conversation
    end

    private

    attr_reader :appointments, :perspective, :query, :selected_conversation_id

    def build_conversations
      grouped_appointments.map.with_index do |appointment, index|
        build_conversation(appointment, index)
      end
    end

    def grouped_appointments
      appointments
        .group_by { |appointment| counterpart_id_for(appointment) }
        .values
        .map { |group| group.max_by(&:scheduled_at) }
        .sort_by { |appointment| -appointment.scheduled_at.to_i }
    end

    def counterpart_id_for(appointment)
      patient_perspective? ? appointment.professional_id : appointment.patient_id
    end

    def build_conversation(appointment, index)
      counterpart = patient_perspective? ? appointment.professional : appointment.patient

      Conversation.new(
        id: counterpart_id_for(appointment).to_s,
        counterpart_name: counterpart.full_name,
        counterpart_meta: counterpart_meta_for(counterpart),
        role_badge: patient_perspective? ? "Psicologo" : "Paciente",
        preview: preview_for(appointment),
        activity_label: activity_label_for(index),
        unread_count: unread_count_for(appointment),
        avatar_tone: avatar_tones.fetch(index % avatar_tones.size),
        messages: messages_for(appointment)
      )
    end

    def counterpart_meta_for(counterpart)
      return counterpart.crp if patient_perspective?

      details = []
      details << counterpart.location if counterpart.location.present?
      details << counterpart.associated_conditions_list.first if counterpart.respond_to?(:associated_conditions_list)
      details.compact_blank.first || "Paciente em acompanhamento"
    end

    def preview_for(appointment)
      case appointment.status.to_s
      when "pending_acceptance"
        patient_perspective? ? "Sua solicitacao chegou para confirmacao." : "Nova solicitacao aguardando seu aceite."
      when "cancelled"
        "Podemos reorganizar um novo horario quando fizer sentido."
      else
        "Sessao prevista para #{I18n.l(appointment.scheduled_at, format: :short)}."
      end
    end

    def unread_count_for(appointment)
      return 1 if appointment.status_pending_acceptance?
      return 1 if patient_perspective? && appointment.status_scheduled?

      0
    end

    def activity_label_for(index)
      [ "12m", "24m", "1h", "5h", "2d", "1sem" ][index % 6]
    end

    def messages_for(appointment)
      reference_time = [ appointment.scheduled_at - 2.days, Time.current - 45.minutes ].min

      patient_perspective? ? patient_messages(appointment, reference_time) : professional_messages(appointment, reference_time)
    end

    def patient_messages(appointment, reference_time)
      patient_first_name = appointment.patient.full_name.to_s.split.first

      [
        message_entry("1", "Oi, #{patient_first_name}! Vi sua solicitacao por aqui.", false, reference_time),
        message_entry("2", "Quero confirmar se esse formato online faz sentido para a primeira conversa.", true, reference_time + 8.minutes),
        message_entry("3", professional_status_reply_for(appointment), false, reference_time + 16.minutes),
        message_entry("4", "Perfeito, vou acompanhar por aqui e me organizar para esse horario.", true, reference_time + 23.minutes)
      ]
    end

    def professional_messages(appointment, reference_time)
      [
        message_entry("1", "Ola! Acabei de ver seu pedido de agendamento.", true, reference_time),
        message_entry("2", "Queria muito seguir com a sessao, especialmente nesse horario.", false, reference_time + 7.minutes),
        message_entry("3", professional_status_reply_for(appointment), true, reference_time + 15.minutes),
        message_entry("4", "Obrigada. Fico no aguardo por aqui.", false, reference_time + 21.minutes)
      ]
    end

    def professional_status_reply_for(appointment)
      formatted_slot = I18n.l(appointment.scheduled_at, format: :short)

      case appointment.status.to_s
      when "pending_acceptance"
        "Estou revisando minha agenda e te respondo em breve sobre #{formatted_slot}."
      when "cancelled"
        "Esse horario nao seguiu adiante, mas podemos construir um novo encaixe quando desejar."
      else
        "Consegui reservar #{formatted_slot} para a nossa conversa."
      end
    end

    def message_entry(id, body, outbound, timestamp)
      MessageEntry.new(
        id: id,
        body: body,
        outbound: outbound,
        timestamp: timestamp,
        meta: I18n.l(timestamp, format: :short)
      )
    end

    def filter_conversations(conversations)
      return conversations if query.blank?

      normalized_query = query.downcase

      conversations.select do |conversation|
        [
          conversation.counterpart_name,
          conversation.counterpart_meta,
          conversation.preview
        ].compact.join(" ").downcase.include?(normalized_query)
      end
    end

    def select_conversation
      conversations.find { |conversation| conversation.id == selected_conversation_id } || conversations.first
    end

    def patient_perspective?
      perspective == :patient
    end

    def avatar_tones
      [
        "bg-[#DCE8FF] text-[#4F7DF3]",
        "bg-[#E6F5F0] text-[#2E7D5A]",
        "bg-[#F4E8FF] text-[#7C4DFF]",
        "bg-[#FFE8EF] text-[#C84A74]",
        "bg-[#FFF4E6] text-[#AF6A00]"
      ]
    end
  end
end
