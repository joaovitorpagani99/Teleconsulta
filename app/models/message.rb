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
  include ActionView::RecordIdentifier

  belongs_to :conversation, touch: true
  belongs_to :sender, class_name: "User"

  validates :body, presence: true, length: { maximum: 1000 }
  validate :sender_must_belong_to_conversation

  after_create_commit :broadcast_updates

  private

  def sender_must_belong_to_conversation
    return if conversation.blank? || sender.blank?
    return if conversation.participant?(sender)

    errors.add(:sender, "precisa participar da conversa")
  end

  def broadcast_updates
    conversation.participants.each do |participant|
      broadcast_append_to(
        [ participant, conversation, :messages ],
        target: dom_id(conversation, :messages),
        partial: "shared/messages/message",
        locals: { message: self, viewer: participant }
      )

      broadcast_replace_to(
        [ participant, :messages_inbox ],
        target: "messages_conversations_list",
        partial: "shared/messages/conversations_list",
        locals: {
          conversations: participant_conversations_for(participant),
          current_user: participant,
          query: nil,
          active_conversation_id: nil
        }
      )
    end
  end

  def participant_conversations_for(participant)
    scope = if participant.patient?
      participant.patient.conversations
    else
      participant.professional.conversations
    end

    scope.with_participants.includes(messages: :sender).sort_by { |item| -item.last_activity_at.to_i }
  end
end
