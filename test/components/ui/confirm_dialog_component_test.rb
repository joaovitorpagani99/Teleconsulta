# frozen_string_literal: true

require "test_helper"

class Ui::ConfirmDialogComponentTest < ViewComponent::TestCase
  def test_trigger_opens_the_dialog_instead_of_submitting
    render_inline(confirm_dialog)

    assert_selector "[data-controller='dialog'] button[type='button'][data-action='dialog#open']", text: "Cancelar consulta"
  end

  def test_dialog_shows_title_and_message
    render_inline(confirm_dialog)

    assert_selector "dialog[data-dialog-target='dialog'] h2", text: "Cancelar esta consulta?", visible: :all
    assert_text :all, "Essa acao nao pode ser desfeita."
  end

  def test_confirm_button_submits_to_the_url_with_the_method
    render_inline(confirm_dialog)

    assert_selector "dialog form[action='/app/paciente/appointments/1/cancel'] input[name='_method'][value='patch']", visible: :all
    assert_selector "dialog form button[type='submit']", text: "Sim, cancelar", visible: :all
  end

  def test_back_button_only_closes_the_dialog
    render_inline(confirm_dialog)

    assert_selector "dialog button[type='button'][data-action='dialog#close']", text: "Voltar", visible: :all
  end

  def test_title_names_the_dialog_for_screen_readers
    render_inline(confirm_dialog)

    assert_selector "dialog[aria-labelledby='confirm-dialog-app-paciente-appointments-1-cancel']", visible: :all
    assert_selector "h2#confirm-dialog-app-paciente-appointments-1-cancel", visible: :all
  end

  private

  def confirm_dialog
    Ui::ConfirmDialogComponent.new(
      trigger_label: "Cancelar consulta",
      title: "Cancelar esta consulta?",
      message: "O horario sera liberado na agenda. Essa acao nao pode ser desfeita.",
      confirm_label: "Sim, cancelar",
      url: "/app/paciente/appointments/1/cancel"
    )
  end
end
