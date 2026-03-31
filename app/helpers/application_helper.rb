module ApplicationHelper
  def page_title(value = nil)
    content_for(:title, value) if value.present?
  end

  def formatted_price(cents)
    number_to_currency(cents.to_i / 100.0, unit: "R$ ", separator: ",", delimiter: ".")
  end

  def appointment_status_label(status)
    {
      "pending" => "Pendente",
      "confirmed" => "Confirmada",
      "declined" => "Recusada",
      "cancelled" => "Cancelada"
    }.fetch(status.to_s, status.to_s.humanize)
  end

  def appointment_status_classes(status)
    {
      "pending" => "bg-amber-100 text-amber-900 ring-amber-200",
      "confirmed" => "bg-emerald-100 text-emerald-900 ring-emerald-200",
      "declined" => "bg-rose-100 text-rose-900 ring-rose-200",
      "cancelled" => "bg-slate-200 text-slate-700 ring-slate-300"
    }.fetch(status.to_s, "bg-slate-100 text-slate-900 ring-slate-200")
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
end
