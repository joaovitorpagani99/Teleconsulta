require "test_helper"

class Ui::AvatarComponentTest < ViewComponent::TestCase
  test "renders the placeholder when the person has no photo" do
    rendered = render_inline(Ui::AvatarComponent.new(person: professionals(:juliana))).to_html

    assert_includes rendered, "professional-avatar-placeholder"
    assert_includes rendered, "Foto de perfil de #{professionals(:juliana).full_name}"
  end

  test "renders the uploaded photo" do
    professional = professionals(:juliana)
    professional.photo.attach(io: file_fixture("avatar.png").open, filename: "avatar.png", content_type: "image/png")

    rendered = render_inline(Ui::AvatarComponent.new(person: professional)).to_html

    assert_not_includes rendered, "professional-avatar-placeholder"
    assert_includes rendered, "/rails/active_storage/"
  end

  test "renders the placeholder while a rejected photo is not saved" do
    professional = professionals(:juliana)
    professional.assign_attributes(photo: Rack::Test::UploadedFile.new(file_fixture("notes.txt"), "text/plain"))

    rendered = render_inline(Ui::AvatarComponent.new(person: professional)).to_html

    assert_includes rendered, "professional-avatar-placeholder"
  end
end
