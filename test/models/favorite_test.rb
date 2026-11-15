require "test_helper"

class FavoriteTest < ActiveSupport::TestCase
  test "patient cannot favorite the same professional twice" do
    patients(:camila).favorites.create!(professional: professionals(:juliana))

    duplicate = patients(:camila).favorites.build(professional: professionals(:juliana))

    assert_not duplicate.valid?
  end
end
