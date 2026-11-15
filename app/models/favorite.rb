class Favorite < ApplicationRecord
  belongs_to :patient
  belongs_to :professional

  validates :professional_id, uniqueness: { scope: :patient_id }
end
