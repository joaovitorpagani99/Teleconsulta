# frozen_string_literal: true

class Ui::InputComponentPreview < ViewComponent::Preview
  # http://localhost:3000/rails/view_components/ui/input_component/default
  def default
    render(Ui::InputComponent.new(name: "email", label: "E-mail", placeholder: "voce@exemplo.com", type: "email"))
  end

  def password
    render(Ui::InputComponent.new(name: "password", label: "Senha", placeholder: "********", type: "password"))
  end
end

