# == Schema Information
#
# Table name: professional_time_offs
#
#  id              :bigint           not null, primary key
#  ends_at         :datetime         not null
#  kind            :integer          default("personal"), not null
#  notes           :string
#  starts_at       :datetime         not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  professional_id :bigint           not null
#
# Indexes
#
#  index_professional_time_offs_on_professional_and_range  (professional_id,starts_at,ends_at)
#  index_professional_time_offs_on_professional_id         (professional_id)
#
# Foreign Keys
#
#  fk_rails_...  (professional_id => professionals.id)
#
class ProfessionalTimeOff < ApplicationRecord
  belongs_to :professional

  enum :kind, { personal: 0, vacation: 1, holiday: 2, blocked: 3 }, prefix: true

  scope :overlapping, ->(starts_at, ends_at) { where("starts_at < ? AND ends_at > ?", ends_at, starts_at) }

  validates :starts_at, :ends_at, :kind, presence: true
  validate :time_range_is_valid

  private

  def time_range_is_valid
    return if starts_at.blank? || ends_at.blank?
    return if starts_at < ends_at

    errors.add(:ends_at, "deve ser maior que o inicio do bloqueio")
  end
end
