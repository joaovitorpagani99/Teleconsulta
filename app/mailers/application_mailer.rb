class ApplicationMailer < ActionMailer::Base
  default from: -> { ENV.fetch("MAILER_FROM", "Soul Telemedicina <no-reply@example.com>") }
  layout "mailer"
end
