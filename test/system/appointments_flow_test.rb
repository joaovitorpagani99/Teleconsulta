require "application_system_test_case"

class AppointmentsFlowTest < ApplicationSystemTestCase
  test "paciente agenda e a profissional aceita a consulta" do
    professional = professionals(:juliana)
    date, time = free_slot_for(professional)

    login_as users(:patient_user_two)
    visit new_patient_professional_appointment_path(professional, date: date, time: time)
    click_on "Proximo passo"

    assert_text "Solicitacao de consulta enviada. Aguarde a confirmacao do profissional."
    appointment = patients(:rafael).appointments.find_by!(professional: professional)
    assert appointment.status_pending_acceptance?

    logout
    login_as users(:professional_user)
    visit professional_appointment_path(appointment)
    click_on "Aceitar consulta"

    assert_text "Consulta aceita com sucesso."
    assert appointment.reload.status_scheduled?
  end

  test "dois pacientes no mesmo horario: o segundo recebe aviso de choque de horario" do
    professional = professionals(:juliana)
    date, time = free_slot_for(professional)

    using_session(:rafael) do
      login_as users(:patient_user_two)
      visit new_patient_professional_appointment_path(professional, date: date, time: time)
    end

    using_session(:camila) do
      login_as users(:patient_user)
      visit new_patient_professional_appointment_path(professional, date: date, time: time)
      click_on "Proximo passo"
      assert_text "Solicitacao de consulta enviada."
    end

    using_session(:rafael) do
      click_on "Proximo passo"

      assert_text "Esse horário acabou de ser reservado. Escolha outro."
      assert_not patients(:rafael).appointments.exists?(professional: professional)
    end
  end

  test "paciente remarca a consulta para outro horario livre" do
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

  test "paciente cancela a consulta pelo modal e nao pode mais remarcar" do
    appointment = appointments(:camila_juliana)

    login_as users(:patient_user)
    visit patient_appointment_path(appointment)
    click_on "Cancelar consulta"
    within("dialog[open]") { click_on "Sim, cancelar" }

    assert_text "Consulta cancelada com sucesso."
    assert appointment.reload.status_cancelled?
    assert_no_link "Reagendar consulta"
  end

  test "profissional cancela a consulta pelo modal" do
    appointment = appointments(:camila_juliana)

    login_as users(:professional_user)
    visit professional_appointment_path(appointment)
    click_on "Cancelar consulta"
    within("dialog[open]") { click_on "Sim, cancelar" }

    assert_text "Consulta cancelada com sucesso."
    assert appointment.reload.status_cancelled?
  end

  test "paciente curte um psicologo e ve no painel" do
    professional = professionals(:juliana)

    login_as users(:patient_user)
    visit patient_professional_path(professional)
    click_on "Curtir"

    assert_text "Psicólogo adicionado aos seus curtidos."
    visit patient_root_path
    assert_text "Meus psicólogos curtidos"
    assert_text professional.full_name
  end

  test "profissional envia foto de perfil e foto invalida mostra aviso sem quebrar" do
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

  test "links de privacidade e termos abrem as paginas publicas" do
    visit root_path
    click_on "Política de Privacidade"
    assert_selector "h1", text: "Política de Privacidade"

    click_on "Termos de Uso"
    assert_selector "h1", text: "Termos de Uso"
  end

  test "paciente ve a confirmacao sem recarregar quando a profissional aceita pelo painel" do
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

  test "paciente nao consegue marcar dois psicologos no mesmo horario" do
    date, time = free_slot_for(professionals(:juliana))
    Appointments::Create.call(patient: patients(:rafael), professional: professionals(:juliana), scheduled_at: Time.zone.parse("#{date} #{time}"), session_mode: "video_call")

    login_as users(:patient_user_two)
    visit new_patient_professional_appointment_path(professionals(:helena), date: date, time: time)
    click_on "Proximo passo"

    assert_text "Você já tem outra consulta nesse horário. Escolha outro."
    assert_not patients(:rafael).appointments.exists?(professional: professionals(:helena))
  end

  test "paciente relata problema tecnico pela sala de video" do
    appointment = appointments(:camila_juliana)

    login_as users(:patient_user)
    visit patient_appointment_video_room_path(appointment, testing: true)
    click_on "Relatar problema técnico"

    assert_text "Aviso enviado pelo chat de mensagens."
    assert_match "problema técnico", Conversation.find_by!(patient: appointment.patient, professional: appointment.professional).messages.last.body
  end

  test "profissional ajusta os horarios e ve na hora os horarios oferecidos" do
    login_as users(:professional_user)
    visit edit_professional_schedule_path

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

  test "paciente enquadra a foto antes de enviar" do
    login_as users(:patient_user)
    visit edit_patient_profile_path

    attach_file "Foto de perfil:", file_fixture("avatar.png").to_s

    assert_text "Arraste a foto para enquadrar o rosto"
    assert_selector "[data-photo-cropper-target='stage'] img[src^='blob:']"
    assert_equal "avatar.jpg", page.evaluate_script("document.querySelector('[data-photo-cropper-target=input]').files[0].name")
  end

  private

  def free_slot_for(professional, excluded_appointment: nil)
    month = Date.current.beginning_of_month
    schedule = professional.available_schedule_for_month(month, excluded_appointment: excluded_appointment)
    schedule = professional.available_schedule_for_month(month.next_month, excluded_appointment: excluded_appointment) if schedule.empty?
    date = schedule.keys.min
    time = professional.available_times_for(date, excluded_appointment: excluded_appointment).values.flatten.first
    [ date.to_s, time ]
  end
end
