class AppointmentMailer < ApplicationMailer
  before_action { @appointment = params[:appointment] }

  def requested
    mail to: @appointment.professional.user.email, subject: t("appointment_mailer.requested.subject")
  end

  def rescheduled
    mail to: @appointment.professional.user.email, subject: t("appointment_mailer.rescheduled.subject")
  end

  def accepted
    mail to: @appointment.patient.user.email, subject: t("appointment_mailer.accepted.subject")
  end

  def cancelled
    @recipient = params[:recipient]
    mail to: @recipient.email, subject: t("appointment_mailer.cancelled.subject")
  end
end
