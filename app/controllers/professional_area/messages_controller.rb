module ProfessionalArea
  class MessagesController < BaseController
    def index
      inbox = Messages::Inbox.for_professional(
        professional: current_user.professional,
        query: params[:query],
        selected_conversation_id: params[:conversation_id]
      )

      @query = params[:query].to_s
      @conversations = inbox.conversations
      @selected_conversation = inbox.selected_conversation

      render partial: "shared/messages/panel", locals: { selected_conversation: @selected_conversation }, layout: false if turbo_frame_request?
    end
  end
end
