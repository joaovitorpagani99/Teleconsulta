module ApplicationHelper
  def page_title(value = nil)
    content_for(:title, value) if value.present?
  end

  def formatted_price(cents)
    number_to_currency(cents.to_i / 100.0, unit: "R$ ", separator: ",", delimiter: ".")
  end

  def appointment_status_label(status)
    {
      "scheduled" => "Agendada",
      "cancelled" => "Cancelada",
      "pending_acceptance" => "Aguardando confirmacao"
    }.fetch(status.to_s, status.to_s.humanize)
  end

  def appointment_status_classes(status)
    {
      "scheduled" => "bg-emerald-100 text-emerald-900 ring-emerald-200",
      "cancelled" => "bg-slate-200 text-slate-700 ring-slate-300",
      "pending_acceptance" => "bg-amber-100 text-amber-900 ring-amber-200"
    }.fetch(status.to_s, "bg-slate-100 text-slate-900 ring-slate-200")
  end

  def appointment_session_mode_label(appointment)
    appointment.session_mode_video_call? ? "Ligacao de video" : "Ligacao Telefonica"
  end

  def appointment_video_room_label(appointment)
    appointment.video_room_live_now? ? "Entrar no chat de video" : "Entrar agora para testar"
  end

  def appointment_video_room_params(appointment)
    appointment.video_room_live_now? ? {} : { testing: true }
  end

  def appointment_video_room_hint(appointment)
    if appointment.video_room_live_now?
      "A sala ja esta liberada para a consulta."
    else
      "Voce pode testar camera, audio e conexao antes do horario."
    end
  end

  def greeting_for(time)
    return "Bom dia" if time.hour < 12
    return "Boa tarde" if time.hour < 18

    "Boa noite"
  end

  def weekday_name(day_index)
    I18n.t("date.day_names")[day_index]
  end

  def formatted_slot(time)
    l(time, format: :slot)
  end

  def split_list(value)
    value.to_s.split(",").map(&:strip).reject(&:blank?)
  end

  def messages_activity_label(timestamp)
    return "" if timestamp.blank?

    seconds = (Time.current - timestamp).to_i
    return "#{seconds / 60}m" if seconds < 1.hour
    return "#{seconds / 1.hour}h" if seconds < 1.day
    return "#{seconds / 1.day}d" if seconds < 1.week

    "#{seconds / 1.week}sem"
  end

  def messages_avatar_tone(id)
    [
      "bg-[#DCE8FF] text-[#4F7DF3]",
      "bg-[#E6F5F0] text-[#2E7D5A]",
      "bg-[#F4E8FF] text-[#7C4DFF]",
      "bg-[#FFE8EF] text-[#C84A74]",
      "bg-[#FFF4E6] text-[#AF6A00]"
    ].fetch(id.to_i % 5)
  end
end
