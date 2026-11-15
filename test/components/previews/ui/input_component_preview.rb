# frozen_string_literal: true

class Ui::InputComponentPreview < ViewComponent::Preview
  def default
    render(Ui::InputComponent.new(name: "email", label: "E-mail", placeholder: "voce@exemplo.com", type: "email"))
  end

  def password
    render(Ui::InputComponent.new(name: "password", label: "Senha", placeholder: "********", type: "password"))
  end
end
