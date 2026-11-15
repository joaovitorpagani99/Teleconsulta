require "application_system_test_case"

class AppointmentsFlowTest < ApplicationSystemTestCase
  test "patient and professional log in to schedule accept reschedule and cancel an appointment" do
    professional = professionals(:juliana)

    sign_in_through_form(users(:patient_user_two), patient_root_path)
    visit new_patient_professional_appointment_path(professional)
    click_link "16", exact: true
    assert_no_selector "html[aria-busy='true']"
    click_link "07:00", exact: true
    assert_field "appointment[scheduled_at]", type: :hidden, with: Time.zone.local(2026, 11, 16, 7).to_s
    assert_no_selector "html[aria-busy='true']"
    click_on "Proximo passo"

    assert_text "Solicitacao de consulta enviada. Aguarde a confirmacao do profissional."
    appointment = patients(:rafael).appointments.find_by!(professional: professional)
    assert appointment.status_pending_acceptance?
    assert_equal Time.zone.local(2026, 11, 16, 7), appointment.scheduled_at

    click_on "Sair"
    assert_current_path root_path
    sign_in_through_form(users(:professional_user), professional_root_path)
    visit professional_appointment_path(appointment)
    click_on "Aceitar consulta"

    assert_text "Consulta aceita com sucesso."
    assert appointment.reload.status_scheduled?

    click_on "Sair"
    assert_current_path root_path
    sign_in_through_form(users(:patient_user_two), patient_root_path)
    visit patient_appointment_path(appointment)
    assert_text "Agendada"
    click_on "Reagendar consulta"
    click_link "17", exact: true
    assert_no_selector "html[aria-busy='true']"
    click_link "08:15", exact: true
    assert_field "appointment[scheduled_at]", type: :hidden, with: Time.zone.local(2026, 11, 17, 8, 15).to_s
    assert_no_selector "html[aria-busy='true']"
    click_on "Salvar novo horario"

    assert_text "Solicitacao de reagendamento enviada. Aguarde a confirmacao do profissional."
    assert appointment.reload.status_pending_acceptance?
    assert_equal Time.zone.local(2026, 11, 17, 8, 15), appointment.scheduled_at

    click_on "Sair"
    assert_current_path root_path
    sign_in_through_form(users(:professional_user), professional_root_path)
    visit professional_appointment_path(appointment)
    assert_text "08:15"
    click_on "Aceitar consulta"

    assert_text "Consulta aceita com sucesso."
    assert appointment.reload.status_scheduled?

    click_on "Sair"
    assert_current_path root_path
    sign_in_through_form(users(:patient_user_two), patient_root_path)
    visit patient_appointment_path(appointment)
    click_on "Cancelar consulta"
    within("dialog[open]") { click_on "Sim, cancelar" }

    assert_text "Consulta cancelada com sucesso."
    assert appointment.reload.status_cancelled?
    assert_no_link "Reagendar consulta"

    click_on "Sair"
    assert_current_path root_path
    sign_in_through_form(users(:professional_user), professional_root_path)
    visit professional_appointment_path(appointment)
    assert_text "Cancelada"
    assert_no_button "Aceitar consulta"
  end

  test "two patients log in separately and only one can book the same time" do
    professional = professionals(:juliana)
    date, time = free_slot_for(professional)

    using_session(:second_patient) do
      sign_in_through_form(users(:patient_user_two), patient_root_path)
      visit new_patient_professional_appointment_path(professional, date: date, time: time)
    end

    using_session(:first_patient) do
      sign_in_through_form(users(:patient_user), patient_root_path)
      visit new_patient_professional_appointment_path(professional, date: date, time: time)
      click_on "Proximo passo"
      assert_text "Solicitacao de consulta enviada."
    end

    using_session(:second_patient) do
      click_on "Proximo passo"

      assert_text "Esse horário acabou de ser reservado. Escolha outro."
      assert_not patients(:rafael).appointments.exists?(professional: professional)
      assert patients(:camila).appointments.exists?(professional: professional, scheduled_at: Time.zone.parse("#{date} #{time}"))
    end
  end

  test "patient reschedules the appointment to another free time" do
    appointment = appointments(:camila_juliana)
    date, time = free_slot_for(appointment.professional, excluded_appointment: appointment)

    login_as users(:patient_user)
    visit patient_appointment_path(appointment)
    click_on "Reagendar consulta"
    visit new_patient_appointment_reschedule_path(appointment, date: date, time: time)
    click_on "Salvar novo horario"

    assert_text "Solicitacao de reagendamento enviada. Aguarde a confirmacao do profissional."
    assert_equal Time.zone.parse("#{date} #{time}").to_i, appointment.reload.scheduled_at.to_i
    assert appointment.status_pending_acceptance?
  end

  test "patient cancels through the dialog and can no longer reschedule" do
    appointment = appointments(:camila_juliana)

    login_as users(:patient_user)
    visit patient_appointment_path(appointment)
    click_on "Cancelar consulta"
    within("dialog[open]") { click_on "Sim, cancelar" }

    assert_text "Consulta cancelada com sucesso."
    assert appointment.reload.status_cancelled?
    assert_no_link "Reagendar consulta"
  end

  test "professional cancels through the dialog" do
    appointment = appointments(:camila_juliana)

    login_as users(:professional_user)
    visit professional_appointment_path(appointment)
    click_on "Cancelar consulta"
    within("dialog[open]") { click_on "Sim, cancelar" }

    assert_text "Consulta cancelada com sucesso."
    assert appointment.reload.status_cancelled?
  end

  test "patient likes a professional and sees them on the dashboard" do
    professional = professionals(:juliana)

    login_as users(:patient_user)
    visit patient_professional_path(professional)
    click_on "Curtir"

    assert_text "Psicólogo adicionado aos seus curtidos."
    visit patient_root_path
    assert_text "Meus psicólogos curtidos"
    assert_text professional.full_name
  end

  test "professional uploads a photo and an invalid file shows a warning" do
    login_as users(:professional_user)
    visit edit_professional_profile_path
    attach_file "user[professional_attributes][photo]", file_fixture("notes.txt")
    click_on "Salvar Alteracoes"

    assert_text "JPG, PNG ou WEBP"

    attach_file "user[professional_attributes][photo]", file_fixture("avatar.png")
    click_on "Salvar Alteracoes"

    assert_text "Perfil atualizado com sucesso."
    assert professionals(:juliana).reload.photo.attached?
  end

  test "privacy and terms links open the public pages" do
    visit root_path
    click_on "Política de Privacidade"
    assert_selector "h1", text: "Política de Privacidade"

    click_on "Termos de Uso"
    assert_selector "h1", text: "Termos de Uso"
  end

  test "patient sees the confirmation without reloading when the professional accepts from the dashboard" do
    professional = professionals(:juliana)
    date, time = free_slot_for(professional)
    appointment = Appointments::Create.call(patient: patients(:rafael), professional:, scheduled_at: Time.zone.parse("#{date} #{time}"), session_mode: "video_call").appointment

    using_session(:rafael) do
      login_as users(:patient_user_two)
      visit patient_appointment_path(appointment)
      assert_text "Aguardando confirmação"
    end

    using_session(:juliana) do
      login_as users(:professional_user)
      visit professional_root_path
      find("form[action='#{accept_professional_appointment_path(appointment)}'] button").click
      assert_text "Consulta aceita com sucesso."
      assert_current_path professional_root_path
    end

    using_session(:rafael) do
      assert_text "Agendada"
      visit patient_messages_path
      assert_text "Consulta confirmada para"
    end
  end

  test "patient cannot book two professionals at the same time" do
    date, time = free_slot_for(professionals(:juliana))
    Appointments::Create.call(patient: patients(:rafael), professional: professionals(:juliana), scheduled_at: Time.zone.parse("#{date} #{time}"), session_mode: "video_call")

    login_as users(:patient_user_two)
    visit new_patient_professional_appointment_path(professionals(:helena), date: date, time: time)
    click_on "Proximo passo"

    assert_text "Você já tem outra consulta nesse horário. Escolha outro."
    assert_not patients(:rafael).appointments.exists?(professional: professionals(:helena))
  end

  test "patient reports a technical problem from the video room" do
    appointment = appointments(:camila_juliana)

    login_as users(:patient_user)
    visit patient_appointment_video_room_path(appointment, testing: true)
    click_on "Relatar problema técnico"

    assert_text "Aviso enviado pelo chat de mensagens."
    assert_match "problema técnico", Conversation.find_by!(patient: appointment.patient, professional: appointment.professional).messages.last.body
  end

  test "professional opens schedule settings from the menu and previews available times" do
    login_as users(:professional_user)
    visit professional_root_path
    click_on "Horários"

    assert_current_path edit_professional_schedule_path

    within "#schedule_monday" do
      fill_in "Sessão (min)", with: "50"
      fill_in "Intervalo (min)", with: "10"
      fill_in "Início", with: "08:00"
      fill_in "Fim", with: "12:00"
      fill_in "Almoço começa", with: ""
      fill_in "Almoço termina", with: ""
      find("[data-schedule-day-target='preview']").click
      assert_text "08:00 · 09:00 · 10:00 · 11:00"
    end

    within "#schedule_saturday" do
      assert_text "Sem atendimento neste dia."
    end

    click_on "Salvar horários"

    assert_text "Horários de atendimento atualizados."
    assert_equal 50, professional_schedules(:juliana_monday).reload.slot_duration_minutes
  end

  test "patient frames the photo before uploading" do
    login_as users(:patient_user)
    visit edit_patient_profile_path

    attach_file "Foto de perfil:", file_fixture("avatar.png").to_s

    assert_text "Arraste a foto para enquadrar o rosto"
    assert_selector "[data-photo-cropper-target='stage'] img[src^='blob:']"
    assert_equal "avatar.jpg", page.evaluate_script("document.querySelector('[data-photo-cropper-target=input]').files[0].name")
  end

  private

  def sign_in_through_form(user, expected_path)
    visit new_user_session_path
    fill_in "E-mail", with: user.email
    fill_in "Senha", with: "123456"
    click_button "Entrar", exact: true
    assert_current_path expected_path
  end

  def free_slot_for(professional, excluded_appointment: nil)
    month = Date.current.beginning_of_month
    schedule = professional.available_schedule_for_month(month, excluded_appointment: excluded_appointment)
    schedule = professional.available_schedule_for_month(month.next_month, excluded_appointment: excluded_appointment) if schedule.empty?
    date = schedule.keys.min
    time = professional.available_times_for(date, excluded_appointment: excluded_appointment).values.flatten.first
    [ date.to_s, time ]
  end
end
