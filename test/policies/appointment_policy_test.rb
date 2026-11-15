require "test_helper"

class AppointmentPolicyTest < ActiveSupport::TestCase
  test "patient of the appointment can view, cancel, reschedule and join the video room" do
    policy = AppointmentPolicy.new(users(:patient_user), appointments(:camila_juliana))

    assert policy.show?
    assert policy.cancel?
    assert policy.reschedule?
    assert policy.video_room?
  end

  test "patient of the appointment cannot accept it" do
    policy = AppointmentPolicy.new(users(:patient_user), appointments(:camila_juliana))

    assert_not policy.accept?
  end

  test "professional of the appointment can view, accept, cancel and join the video room" do
    policy = AppointmentPolicy.new(users(:professional_user), appointments(:camila_juliana))

    assert policy.show?
    assert policy.accept?
    assert policy.cancel?
    assert policy.video_room?
  end

  test "professional of the appointment cannot reschedule it" do
    policy = AppointmentPolicy.new(users(:professional_user), appointments(:camila_juliana))

    assert_not policy.reschedule?
  end

  test "another patient cannot view or join the appointment" do
    policy = AppointmentPolicy.new(users(:patient_user_two), appointments(:camila_juliana))

    assert_not policy.show?
    assert_not policy.cancel?
    assert_not policy.video_room?
  end

  test "another professional cannot accept the appointment" do
    policy = AppointmentPolicy.new(users(:professional_user_two), appointments(:camila_juliana))

    assert_not policy.accept?
  end

  test "patient scope returns only the patient appointments" do
    appointments = AppointmentPolicy::Scope.new(users(:patient_user), Appointment).resolve

    assert_includes appointments, appointments(:camila_juliana)
    assert_not_includes appointments, appointments(:rafael_thiago)
  end

  test "professional scope returns only the professional appointments" do
    appointments = AppointmentPolicy::Scope.new(users(:professional_user), Appointment).resolve

    assert_includes appointments, appointments(:camila_juliana)
    assert_not_includes appointments, appointments(:camila_helena)
  end
end
