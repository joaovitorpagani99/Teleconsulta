# == Schema Information
#
# Table name: favorites
#
#  id              :bigint           not null, primary key
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  patient_id      :bigint           not null
#  professional_id :bigint           not null
#
# Indexes
#
#  index_favorites_on_patient_id                      (patient_id)
#  index_favorites_on_patient_id_and_professional_id  (patient_id,professional_id) UNIQUE
#  index_favorites_on_professional_id                 (professional_id)
#
# Foreign Keys
#
#  fk_rails_...  (patient_id => patients.id)
#  fk_rails_...  (professional_id => professionals.id)
#
class Favorite < ApplicationRecord
  belongs_to :patient
  belongs_to :professional

  validates :professional_id, uniqueness: { scope: :patient_id }
end
