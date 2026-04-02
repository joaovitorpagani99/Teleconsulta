# frozen_string_literal: true

class Ui::CardComponentPreview < ViewComponent::Preview
  # http://localhost:3000/rails/view_components/ui/card_component/default
  def default
    render(Ui::CardComponent.new(class_name: "w-[520px]")) do
      tag.div(class: "p-6") do
        safe_join(
          [
            tag.h3("Card title", class: "font-[Poppins] text-xl font-semibold text-[#49454F]"),
            tag.p("Conteudo do card aqui.", class: "mt-2 font-[Inter] text-slate-700")
          ]
        )
      end
    end
  end

  def fixed_height
    render(Ui::CardComponent.new(class_name: "w-[520px] h-[220px]")) do
      tag.div("Card com altura fixa", class: "p-6 font-[Inter]")
    end
  end
end

