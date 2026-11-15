class AppointmentAvailability
  DAY_NAMES = [ "DOM", "SEG", "TER", "QUA", "QUI", "SEX", "SAB" ].freeze

  attr_reader :professional, :month, :selected_date, :selected_time

  def self.from_params(professional:, params:, chosen_at: nil, excluded_appointment: nil)
    new(
      professional: professional,
      month: parse_month(params[:month]) || chosen_at&.to_date&.beginning_of_month || Date.current.beginning_of_month,
      selected_date: params[:date] || chosen_at&.to_date,
      selected_time: params[:time] || chosen_at&.strftime("%H:%M"),
      excluded_appointment: excluded_appointment
    )
  end

  def self.parse_datetime(value)
    Time.zone.parse(value.to_s) if value.present?
  rescue ArgumentError
    nil
  end

  def self.parse_month(value)
    Date.strptime(value, "%Y-%m") if value.present?
  rescue ArgumentError
    nil
  end
  private_class_method :parse_month

  def initialize(professional:, month:, selected_date: nil, selected_time: nil, excluded_appointment: nil)
    @professional = professional
    @month = month.beginning_of_month
    @availability = professional.available_schedule_for_month(@month, excluded_appointment: excluded_appointment)
    @available_dates = @availability.keys.sort
    @selected_date = valid_selected_date(selected_date) || @available_dates.first
    @selected_time = valid_selected_time(selected_time)
  end

  def available_dates
    @available_dates
  end

  def session_types
    Appointment.session_mode_options
  end

  def month_label
    "#{month_name} #{month.year}"
  end

  def previous_month
    month.prev_month
  end

  def next_month
    month.next_month
  end

  def day_names
    DAY_NAMES
  end

  def calendar_weeks
    first_day = month.beginning_of_month.beginning_of_week(:sunday)
    last_day = month.end_of_month.end_of_week(:sunday)

    (first_day..last_day).to_a.each_slice(7).map do |week|
      week.map do |date|
        {
          date: date,
          current_month: date.month == month.month,
          available: available_dates.include?(date),
          selected: date == selected_date
        }
      end
    end
  end

  def time_groups
    {
      morning: "MANHA",
      afternoon: "TARDE",
      night: "NOITE"
    }.map do |key, label|
      {
        key: key,
        label: label,
        times: @availability.fetch(selected_date, {}).fetch(key, [])
      }
    end
  end

  def scheduled_at
    return if selected_date.blank? || selected_time.blank?

    Time.zone.parse("#{selected_date} #{selected_time}")
  end

  private

  def valid_selected_date(date)
    return if date.blank?

    parsed_date = date.is_a?(Date) ? date : Date.iso8601(date.to_s)
    parsed_date if available_dates.include?(parsed_date)
  rescue ArgumentError
    nil
  end

  def valid_selected_time(time)
    return if time.blank? || selected_date.blank?

    time if @availability.fetch(selected_date, {}).values.flatten.include?(time)
  end

  def month_name
    I18n.t("date.month_names")[month.month].to_s.capitalize
  end
end
