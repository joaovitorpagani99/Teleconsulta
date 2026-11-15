require "test_helper"

class ConversationPolicyTest < ActiveSupport::TestCase
  test "patient scope returns only the patient conversations" do
    conversations = ConversationPolicy::Scope.new(users(:patient_user), Conversation).resolve

    assert_includes conversations, conversations(:camila_juliana)
    assert_not_includes conversations, conversations(:rafael_thiago)
  end

  test "professional scope returns only the professional conversations" do
    conversations = ConversationPolicy::Scope.new(users(:professional_user), Conversation).resolve

    assert_includes conversations, conversations(:camila_juliana)
    assert_not_includes conversations, conversations(:camila_helena)
  end
end
