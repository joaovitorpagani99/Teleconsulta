module ProfessionalArea
  class MessagesController < BaseController
    before_action :set_conversation, only: :create

    def index
      Conversation.ensure_for_appointments!(current_user.professional.appointments.includes(patient: :user))
      load_inbox
      @selected_conversation&.record&.mark_read_for!(current_user)
      load_inbox if @selected_conversation.present?
    end

    def create
      message = @conversation.messages.build(message_params.merge(sender: current_user))

      # Volta para a tela de onde veio (com a busca e a conversa da URL).
      fallback_path = professional_messages_path(conversation_id: @conversation.id)

      if message.save
        @conversation.mark_read_for!(current_user)
        redirect_back_or_to fallback_path
      else
        alert = "Nao foi possivel enviar: #{message.errors.full_messages.to_sentence}."

        respond_to do |format|
          # 422 faz o Turbo tratar o envio como falho: o composer nao apaga o
          # rascunho, e so o aviso e atualizado na tela.
          format.turbo_stream do
            flash.now[:alert] = alert
            render turbo_stream: turbo_stream.update("flash_messages", partial: "shared/flash"), status: :unprocessable_entity
          end
          format.html { redirect_back_or_to fallback_path, alert: }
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
