class Ui::AvatarComponent < ViewComponent::Base
  PLACEHOLDER = "branding/professional-avatar-placeholder.svg".freeze
  private_constant :PLACEHOLDER

  def initialize(person:, class_name: "")
    @person = person
    @class_name = class_name
  end

  def call
    image_tag source, alt: t("ui.avatar.alt", name: @person.full_name), class: @class_name
  end

  private

  def source
    @person.photo.attached? ? @person.photo.variant(:thumb) : PLACEHOLDER
  end
end
