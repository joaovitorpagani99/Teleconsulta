# == Schema Information
#
# Table name: users
#
#  id                     :bigint           not null, primary key
#  email                  :string           default(""), not null
#  encrypted_password     :string           default(""), not null
#  full_name              :string
#  remember_created_at    :datetime
#  reset_password_sent_at :datetime
#  reset_password_token   :string
#  role                   :integer
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#
# Indexes
#
#  index_users_on_email                 (email) UNIQUE
#  index_users_on_reset_password_token  (reset_password_token) UNIQUE
#
require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "is invalid without full name" do
    user = User.new(
      role: :patient,
      full_name: nil,
      email: "no-name@example.com",
      password: "123456",
      password_confirmation: "123456"
    )

    assert_not user.valid?
    assert_includes user.errors[:full_name], "nao pode ficar em branco"
  end

  test "normalizes email" do
    user = User.new(
      role: :patient,
      full_name: "Nome",
      email: "  TEST@Example.COM ",
      password: "123456",
      password_confirmation: "123456"
    )

    user.valid?
    assert_equal "test@example.com", user.email
  end

  test "role must be one of the enum values" do
    user = User.new(
      role: nil,
      full_name: "Nome",
      email: "role-missing@example.com",
      password: "123456",
      password_confirmation: "123456"
    )

    assert_not user.valid?
    assert user.errors[:role].any?
  end
end
