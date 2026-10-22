# == Schema Information
#
# Table name: conversations
#
#  id                        :bigint           not null, primary key
#  patient_last_read_at      :datetime
#  professional_last_read_at :datetime
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  patient_id                :bigint           not null
#  professional_id           :bigint           not null
#
# Indexes
#
#  index_conversations_on_patient_id                      (patient_id)
#  index_conversations_on_patient_id_and_professional_id  (patient_id,professional_id) UNIQUE
#  index_conversations_on_professional_id                 (professional_id)
#
# Foreign Keys
#
#  fk_rails_...  (patient_id => patients.id)
#  fk_rails_...  (professional_id => professionals.id)
#
require "test_helper"

class ConversationTest < ActiveSupport::TestCase
  test "is valid with fixture data" do
    assert conversations(:camila_juliana).valid?
  end

  test "requires an appointment between patient and professional" do
    conversation = Conversation.new(patient: patients(:camila), professional: professionals(:marina))

    assert_not conversation.valid?
    assert_includes conversation.errors[:base], "precisa de uma consulta relacionada entre paciente e profissional"
  end

  test "returns counterpart for the current user" do
    conversation = conversations(:camila_juliana)

    assert_equal professionals(:juliana), conversation.counterpart_for(users(:patient_user))
    assert_equal patients(:camila), conversation.counterpart_for(users(:professional_user))
  end

  test "counts unread messages for each participant" do
    conversation = conversations(:camila_juliana)

    assert_equal 1, conversation.unread_count_for(users(:patient_user))
    assert_equal 0, conversation.unread_count_for(users(:professional_user))
  end

  test "next video appointment ignores phone, cancelled and finished appointments" do
    video = conversations(:camila_juliana)
    phone_only = conversations(:camila_lucas)

    assert_equal appointments(:camila_juliana), video.next_video_appointment
    assert_nil phone_only.next_video_appointment, "consulta por telefone nao tem sala"

    appointments(:camila_juliana).update_columns(status: Appointment.statuses[:cancelled])
    assert_nil video.next_video_appointment, "consulta cancelada nao tem sala"
  end
end
