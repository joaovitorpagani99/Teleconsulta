# == Schema Information
#
# Table name: professional_schedules
#
#  id                     :bigint           not null, primary key
#  active                 :boolean          default(TRUE), not null
#  break_duration_minutes :integer          default(15), not null
#  ends_at                :time             not null
#  lunch_ends_at          :time
#  lunch_starts_at        :time
#  slot_duration_minutes  :integer          default(60), not null
#  starts_at              :time             not null
#  weekday                :integer          not null
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  professional_id        :bigint           not null
#
# Indexes
#
#  index_professional_schedules_on_professional_id              (professional_id)
#  index_professional_schedules_on_professional_id_and_weekday  (professional_id,weekday) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (professional_id => professionals.id)
#
class ProfessionalSchedule < ApplicationRecord
  WEEKDAYS = {
    sunday: 0,
    monday: 1,
    tuesday: 2,
    wednesday: 3,
    thursday: 4,
    friday: 5,
    saturday: 6
  }.freeze

  NEW_DAY_DEFAULTS = {
    active: false,
    starts_at: "08:00",
    ends_at: "18:00",
    lunch_starts_at: "12:00",
    lunch_ends_at: "13:00",
    slot_duration_minutes: 50,
    break_duration_minutes: 10
  }.freeze

  self.skip_time_zone_conversion_for_attributes = %i[starts_at ends_at lunch_starts_at lunch_ends_at]

  belongs_to :professional

  enum :weekday, WEEKDAYS, prefix: true

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:weekday, :starts_at) }

  validates :weekday, presence: true, uniqueness: { scope: :professional_id }
  validates :starts_at, :ends_at, :slot_duration_minutes, :break_duration_minutes, presence: true
  validates :slot_duration_minutes, numericality: { greater_than: 0 }
  validates :break_duration_minutes, numericality: { greater_than_or_equal_to: 0 }
  validate :working_range_is_valid
  validate :lunch_range_is_valid

  def slot_duration
    slot_duration_minutes.minutes
  end

  def break_duration
    break_duration_minutes.minutes
  end

  def covers_time?(time)
    time_minutes = clock_minutes_for_time(time)

    clock_minutes(:starts_at) <= time_minutes && time_minutes < clock_minutes(:ends_at)
  end

  def lunch_break_covers?(time)
    return false if lunch_starts_at.blank? || lunch_ends_at.blank?

    time_minutes = clock_minutes_for_time(time)

    clock_minutes(:lunch_starts_at) <= time_minutes && time_minutes < clock_minutes(:lunch_ends_at)
  end

  def time_range_for(date)
    {
      starts_at: combine(date, :starts_at),
      ends_at: combine(date, :ends_at),
      lunch_starts_at: lunch_starts_at.present? ? combine(date, :lunch_starts_at) : nil,
      lunch_ends_at: lunch_ends_at.present? ? combine(date, :lunch_ends_at) : nil
    }
  end

  def slot_starts_for(date)
    ranges = time_range_for(date)
    slots = build_slots_in_window(ranges.fetch(:starts_at), ranges.fetch(:lunch_starts_at) || ranges.fetch(:ends_at))

    if ranges.fetch(:lunch_starts_at).present? && ranges.fetch(:lunch_ends_at).present?
      slots += build_slots_in_window(ranges.fetch(:lunch_ends_at), ranges.fetch(:ends_at))
    end

    slots
  end

  def includes_slot_start?(time)
    slot_starts_for(time.to_date).include?(time)
  end

  private

  def combine(date, attribute_name)
    hours, minutes, seconds = clock_parts(attribute_name)

    Time.zone.local(date.year, date.month, date.day, hours, minutes, seconds)
  end

  def normalize_time(time)
    time.respond_to?(:to_time) ? time.to_time : time
  end

  def clock_minutes(attribute_name)
    hours, minutes, = clock_parts(attribute_name)

    (hours * 60) + minutes
  end

  def clock_minutes_for_time(time)
    time_value = normalize_time(time)

    (time_value.hour * 60) + time_value.min
  end

  def clock_parts(attribute_name)
    raw_value = attributes_before_type_cast[attribute_name.to_s]
    return parse_clock_parts(raw_value) if raw_value.present?

    time_value = public_send(attribute_name)
    [ time_value.hour, time_value.min, time_value.sec ]
  end

  def parse_clock_parts(value)
    value.to_s.split(":").map(&:to_i).yield_self do |parts|
      [ parts[0] || 0, parts[1] || 0, parts[2] || 0 ]
    end
  end

  def overlaps_range?(current_start, current_end, range_start, range_end)
    return false if range_start.blank? || range_end.blank?

    current_start < range_end && current_end > range_start
  end

  def build_slots_in_window(window_start, window_end)
    current_start = window_start
    slots = []

    while current_start + slot_duration <= window_end
      slots << current_start
      current_start += slot_duration + break_duration
    end

    slots
  end

  def working_range_is_valid
    return if starts_at.blank? || ends_at.blank?

    return if starts_at < ends_at

    errors.add(:ends_at, :after_start)
  end

  def lunch_range_is_valid
    return if lunch_starts_at.blank? && lunch_ends_at.blank?
    return errors.add(:lunch_ends_at, :required_with_lunch) if lunch_starts_at.present? && lunch_ends_at.blank?
    return errors.add(:lunch_starts_at, :required_with_lunch) if lunch_starts_at.blank? && lunch_ends_at.present?

    unless lunch_starts_at < lunch_ends_at
      errors.add(:lunch_ends_at, :after_lunch_start)
      return
    end

    return if starts_at <= lunch_starts_at && lunch_ends_at <= ends_at

    errors.add(:base, :lunch_outside_working_hours)
  end
end
