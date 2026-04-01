module PatientShared
  extend ActiveSupport::Concern

  private

  def current_patient
    current_user&.patient
  end
end

