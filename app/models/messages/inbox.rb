# frozen_string_literal: true

module Messages
  class Inbox
    ConversationEntry = Data.define(
      :record,
      :counterpart_name,
      :counterpart_meta,
      :role_badge,
      :preview,
      :activity_label,
      :unread_count,
      :avatar_tone,
      :messages
    )

    MessageEntry = Data.define(
      :record,
      :body,
      :outbound,
      :timestamp,
      :meta
    )

    attr_reader :conversations, :selected_conversation

    def self.for_user(user:, conversations:, query: nil, selected_conversation_id: nil)
      new(
        user: user,
        conversations: conversations,
        query: query,
        selected_conversation_id: selected_conversation_id
      )
    end

    def initialize(user:, conversations:, query:, selected_conversation_id:)
      @user = user
      @conversations_scope = Array(conversations)
      @query = query.to_s.strip
      @selected_conversation_id = selected_conversation_id.to_s

      built_conversations = build_conversations
      @conversations = filter_conversations(built_conversations)
      @selected_conversation = select_conversation
    end

    private

    attr_reader :user, :conversations_scope, :query, :selected_conversation_id

    def build_conversations
      ordered_conversations.map do |conversation|
        build_conversation_entry(conversation)
      end
    end

    def ordered_conversations
      conversations_scope.sort_by { |conversation| -conversation.last_activity_at.to_i }
    end

    def build_conversation_entry(conversation)
      counterpart = conversation.counterpart_for(user)
      latest_message = conversation.latest_message

      ConversationEntry.new(
        record: conversation,
        counterpart_name: counterpart.full_name,
        counterpart_meta: conversation.counterpart_meta_for(user),
        role_badge: user.patient? ? I18n.t("messages.roles.professional") : I18n.t("messages.roles.patient"),
        preview: conversation.preview_for(user),
        activity_label: ApplicationController.helpers.messages_activity_label(conversation.last_activity_at),
        unread_count: conversation.unread_count_for(user),
        avatar_tone: ApplicationController.helpers.messages_avatar_tone(conversation.id),
        messages: conversation.messages.order(:created_at).map { |message| build_message_entry(message, latest_message) }
      )
    end

    def build_message_entry(message, latest_message)
      MessageEntry.new(
        record: message,
        body: message.body,
        outbound: message.sender_id == user.id,
        timestamp: message.created_at,
        meta: message_meta_for(message, latest_message)
      )
    end

    def message_meta_for(message, latest_message)
      return I18n.l(message.created_at, format: :short) unless message == latest_message

      "Agora mesmo"
    end

    def filter_conversations(conversations)
      return conversations if query.blank?

      normalized_query = query.downcase

      conversations.select do |conversation|
        [
          conversation.counterpart_name,
          conversation.counterpart_meta,
          conversation.preview
        ].compact.join(" ").downcase.include?(normalized_query)
      end
    end

    def select_conversation
      conversations.find { |conversation| conversation.record.id.to_s == selected_conversation_id } || conversations.first
    end
  end
end
