# == Schema Information
#
# Table name: messages
#
#  id              :bigint           not null, primary key
#  body            :text             not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  conversation_id :bigint           not null
#  sender_id       :bigint           not null
#
# Indexes
#
#  index_messages_on_conversation_id  (conversation_id)
#  index_messages_on_sender_id        (sender_id)
#
# Foreign Keys
#
#  fk_rails_...  (conversation_id => conversations.id)
#  fk_rails_...  (sender_id => users.id)
#
require "test_helper"
require "turbo/broadcastable/test_helper"

class MessageTest < ActiveSupport::TestCase
  # O turbo-rails so inclui este helper depois que o Action Cable carrega; rodando
  # este arquivo sozinho isso nao acontece, entao incluimos aqui.
  include Turbo::Broadcastable::TestHelper
  test "is valid with fixture data" do
    assert messages(:camila_to_juliana).valid?
  end

  test "requires sender to belong to the conversation" do
    message = Message.new(
      conversation: conversations(:camila_juliana),
      sender: users(:professional_user_two),
      body: "Mensagem invalida"
    )

    assert_not message.valid?
    assert_includes message.errors[:sender], "precisa participar da conversa"
  end

  test "requires body" do
    message = Message.new(
      conversation: conversations(:camila_juliana),
      sender: users(:patient_user),
      body: ""
    )

    assert_not message.valid?
    assert message.errors[:body].present?
  end

  test "refreshes the inbox of both participants after being created" do
    conversation = conversations(:camila_juliana)

    assert_turbo_stream_broadcasts [ users(:patient_user), :messages_inbox ], count: 1 do
      streams = capture_turbo_stream_broadcasts [ users(:professional_user), :messages_inbox ] do
        Message.create!(conversation:, sender: users(:patient_user), body: "Oi")
      end

      assert_equal [ "refresh" ], streams.map { |stream| stream["action"] }
    end
  end
end
