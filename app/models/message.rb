# frozen_string_literal: true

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
class Message < ApplicationRecord
  MAX_BODY_LENGTH = 1000

  belongs_to :conversation, touch: true
  belongs_to :sender, class_name: "User"

  validates :body, presence: true, length: { maximum: MAX_BODY_LENGTH }
  validate :sender_must_belong_to_conversation

  after_create_commit :refresh_participants_inboxes

  private

  def sender_must_belong_to_conversation
    return if conversation.blank? || sender.blank?
    return if conversation.participant?(sender)

    errors.add(:sender, "precisa participar da conversa")
  end

  # Cada participante recarrega a propria tela de mensagens (com morph), entao
  # conversa aberta, busca, nao lidas e leitura saem certas da propria URL.
  def refresh_participants_inboxes
    conversation.participants.each do |participant|
      broadcast_refresh_to(participant, :messages_inbox)
    end
  end
end
