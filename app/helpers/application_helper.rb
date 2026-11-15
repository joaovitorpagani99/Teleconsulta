module ApplicationHelper
  def page_title(value = nil)
    content_for(:title, value) if value.present?
  end

  def formatted_price(cents)
    number_to_currency(cents.to_i / 100.0, unit: "R$ ", separator: ",", delimiter: ".")
  end

  def appointment_status_label(status)
    t("appointments.statuses.#{status}")
  end

  def appointment_status_classes(status)
    {
      "scheduled" => "bg-emerald-100 text-emerald-900 ring-emerald-200",
      "cancelled" => "bg-slate-200 text-slate-700 ring-slate-300",
      "pending_acceptance" => "bg-amber-100 text-amber-900 ring-amber-200"
    }.fetch(status.to_s, "bg-slate-100 text-slate-900 ring-slate-200")
  end

  def appointment_session_mode_label(appointment)
    t("appointments.session_modes.#{appointment.session_mode}")
  end

  def appointment_video_room_label(appointment)
    appointment.video_room_live_now? ? t("appointments.video_room.join") : t("appointments.video_room.test")
  end

  def appointment_video_room_params(appointment)
    appointment.video_room_live_now? ? {} : { testing: true }
  end

  def appointment_video_room_hint(appointment)
    if appointment.video_room_live_now?
      t("appointments.video_room.live_hint")
    else
      t("appointments.video_room.test_hint")
    end
  end

  def greeting_for(time)
    return t("greetings.morning") if time.hour < 12
    return t("greetings.afternoon") if time.hour < 18

    t("greetings.evening")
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

    t("messages.activity.weeks", count: seconds / 1.week)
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
