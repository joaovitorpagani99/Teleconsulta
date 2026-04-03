# frozen_string_literal: true

class Ui::DrawerComponent < ViewComponent::Base
  renders_one :trigger

  def initialize(title:, frame_id:, side: :right, panel_width_class: "max-w-[493px]")
    @title = title
    @frame_id = frame_id
    @side = side.to_sym
    @panel_width_class = panel_width_class
  end

  private

  attr_reader :title, :frame_id, :side, :panel_width_class

  def side_value
    side == :left ? "left" : "right"
  end

  def panel_position_classes
    side == :left ? "left-0" : "right-0"
  end

  def panel_transform_classes
    side == :left ? "-translate-x-full" : "translate-x-full"
  end

  def panel_classes
    [
      "pointer-events-auto fixed inset-y-0 z-50 w-full bg-white shadow-[0_20px_60px_rgba(39,92,124,0.18)] transition duration-300 ease-out",
      panel_width_class,
      panel_position_classes,
      panel_transform_classes
    ].join(" ")
  end
end
