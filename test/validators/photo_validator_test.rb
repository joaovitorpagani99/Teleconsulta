require "test_helper"

class PhotoValidatorTest < ActiveSupport::TestCase
  test "accepts a png photo" do
    patient = patients(:camila)
    patient.photo.attach(io: file_fixture("avatar.png").open, filename: "avatar.png", content_type: "image/png")

    assert patient.valid?
  end

  test "rejects a file that is not an image" do
    patient = patients(:camila)
    patient.photo.attach(io: file_fixture("notes.txt").open, filename: "notes.txt", content_type: "text/plain")

    assert_not patient.valid?
    assert_includes patient.errors[:photo], "deve ser uma imagem JPG, PNG ou WEBP"
  end

  test "rejects a photo larger than 5 MB" do
    patient = patients(:camila)
    patient.photo.attach(io: StringIO.new("a" * (5.megabytes + 1)), filename: "big.png", content_type: "image/png")

    assert_not patient.valid?
    assert_includes patient.errors[:photo], "deve ter no máximo 5 MB"
  end
end
