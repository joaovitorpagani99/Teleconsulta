# frozen_string_literal: true

class Ui::ButtonComponentPreview < ViewComponent::Preview
  # http://localhost:3000/rails/view_components/ui/button_component/primary
  def primary
    render(Ui::ButtonComponent.new(label: "Continuar", variant: :primary, size: :lg, pill: true, href: "#"))
  end

  def chip
    render(Ui::ButtonComponent.new(label: "Autoestima", variant: :primary, size: :chip, pill: true))
  end

  def secondary
    render(Ui::ButtonComponent.new(label: "Voltar", variant: :secondary, size: :lg, pill: true, href: "#"))
  end
end

