module ProfessionalArea
  class MessagesController < BaseController
    before_action :set_conversation, only: :create

    def index
      Conversation.ensure_for_appointments!(current_user.professional.appointments.includes(patient: :user))
      load_inbox
      @selected_conversation&.record&.mark_read_for!(current_user)
      load_inbox if @selected_conversation.present?

      render partial: "shared/messages/panel",
             locals: {
               selected_conversation: @selected_conversation,
               current_user:,
               submit_path: professional_messages_path
             },
             layout: false if turbo_frame_request?
    end

    def create
      @message = @conversation.messages.build(message_params.merge(sender: current_user))

      if @message.save
        @conversation.mark_read_for!(current_user)
        respond_to do |format|
          format.html { redirect_to professional_messages_path(conversation_id: @conversation.id), notice: "Mensagem enviada." }
          format.turbo_stream do
            render turbo_stream: turbo_stream.replace(
              "message_composer",
              partial: "shared/messages/composer",
              locals: {
                conversation: @conversation,
                message: Message.new,
                current_user:,
                submit_path: professional_messages_path
              }
            )
          end
        end
      else
        respond_to do |format|
          format.html { redirect_to professional_messages_path(conversation_id: @conversation.id), alert: "Nao foi possivel enviar a mensagem." }
          format.turbo_stream do
            render turbo_stream: turbo_stream.replace(
              "message_composer",
              partial: "shared/messages/composer",
              locals: {
                conversation: @conversation,
                message: @message,
                current_user:,
                submit_path: professional_messages_path
              }
            ), status: :unprocessable_entity
          end
        end
      end
    end

    private

    def accessible_conversations
      current_user.professional.conversations.with_participants.includes(messages: :sender)
    end

    def load_inbox
      inbox = Messages::Inbox.for_user(
        user: current_user,
        conversations: accessible_conversations,
        query: params[:query],
        selected_conversation_id: params[:conversation_id]
      )

      @query = params[:query].to_s
      @conversations = inbox.conversations
      @selected_conversation = inbox.selected_conversation
    end

    def set_conversation
      @conversation = accessible_conversations.find(params.dig(:message, :conversation_id))
    end

    def message_params
      params.require(:message).permit(:body)
    end
  end
end
