require "test_helper"

class MessagePolicyTest < ActiveSupport::TestCase
  test "participant can send a message in the conversation" do
    message = conversations(:camila_juliana).messages.build(body: "Oi", sender: users(:patient_user))

    assert MessagePolicy.new(users(:patient_user), message).create?
  end

  test "outsider cannot send a message in the conversation" do
    message = conversations(:camila_juliana).messages.build(body: "Oi", sender: users(:patient_user_two))

    assert_not MessagePolicy.new(users(:patient_user_two), message).create?
  end
end
