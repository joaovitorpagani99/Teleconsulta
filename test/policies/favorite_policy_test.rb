require "test_helper"

class FavoritePolicyTest < ActiveSupport::TestCase
  test "patient manages the own favorite" do
    favorite = patients(:camila).favorites.build(professional: professionals(:juliana))

    assert FavoritePolicy.new(users(:patient_user), favorite).create?
    assert FavoritePolicy.new(users(:patient_user), favorite).destroy?
  end

  test "another patient cannot manage the favorite" do
    favorite = patients(:camila).favorites.build(professional: professionals(:juliana))

    assert_not FavoritePolicy.new(users(:patient_user_two), favorite).create?
    assert_not FavoritePolicy.new(users(:patient_user_two), favorite).destroy?
  end
end
