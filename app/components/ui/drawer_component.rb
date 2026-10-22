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

  def dialog_classes
    [
      "drawer-dialog m-0 h-dvh max-h-dvh w-full bg-white p-0 shadow-[0_20px_60px_rgba(39,92,124,0.18)] backdrop:bg-slate-950/30",
      side == :left ? "mr-auto" : "ml-auto",
      panel_width_class
    ].join(" ")
  end
end
