namespace :after_party do
  desc 'Deployment task: create_demo_patient_and_appointment'
  task create_demo_patient_and_appointment: :environment do
    puts "Running deploy task 'create_demo_patient_and_appointment'"

    professional_user = User.find_by(email: "juliana.profissional@example.com")

    if professional_user&.professional.blank?
      puts "  pulado: profissional demo (juliana.profissional@example.com) nao encontrado - rode db:seed antes"
    else
      patient_user = User.find_or_initialize_by(email: "paciente.demo@example.com")
      patient_user.full_name = "Paciente Demo"
      patient_user.role = :patient

      if patient_user.new_record?
        patient_user.password = "123456"
        patient_user.password_confirmation = "123456"
      end

      patient_user.build_patient if patient_user.patient.blank?
      patient_user.patient.full_name = "Paciente Demo"
      patient_user.save!

      appointment = Appointment.find_or_initialize_by(
        patient: patient_user.patient,
        professional: professional_user.professional
      )

      if appointment.new_record?
        starts_at = Time.current.change(sec: 0) + 30.minutes

        appointment.scheduled_at = starts_at
        appointment.ends_at = starts_at + 60.minutes
        appointment.session_mode = :video_call
        appointment.status = :scheduled
        appointment.save!
      end

      puts "  paciente demo: paciente.demo@example.com / 123456"
      puts "  consulta demo: ##{appointment.id} com #{professional_user.full_name}, marcada para #{appointment.scheduled_at}"
    end

    # Update task as completed.  If you remove the line below, the task will
    # run with every deploy (or every time you call after_party:run).
    AfterParty::TaskRecord
      .create version: AfterParty::TaskRecorder.new(__FILE__).timestamp
  end
end
