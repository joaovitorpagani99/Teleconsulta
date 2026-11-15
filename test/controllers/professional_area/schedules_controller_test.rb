require "test_helper"

class ProfessionalArea::SchedulesControllerTest < ActionDispatch::IntegrationTest
  test "shows the seven days of the week with the current hours" do
    sign_in users(:professional_user)

    get edit_professional_schedule_url

    assert_response :success
    assert_select "section[data-controller='schedule-day']", 7
    assert_select "#schedule_monday input[type='checkbox'][checked]", 1
    assert_select "#schedule_sunday input[type='checkbox'][checked]", 0
    assert_select "#schedule_monday input[value='07:00']", 1
  end

  test "saves the hours, lunch and interval of a day" do
    sign_in users(:professional_user)
    monday = professional_schedules(:juliana_monday)

    patch professional_schedule_url, params: {
      professional: { professional_schedules_attributes: { "0" => {
        id: monday.id, weekday: "monday", active: "1", starts_at: "09:00", ends_at: "17:00",
        lunch_starts_at: "12:30", lunch_ends_at: "13:30", slot_duration_minutes: "50", break_duration_minutes: "10"
      } } }
    }

    assert_redirected_to edit_professional_schedule_url
    monday.reload
    assert_equal "09:00", monday.starts_at.strftime("%H:%M")
    assert_equal "12:30", monday.lunch_starts_at.strftime("%H:%M")
    assert_equal 50, monday.slot_duration_minutes
    assert_equal 10, monday.break_duration_minutes
  end

  test "opens a day that had no hours" do
    sign_in users(:professional_user)

    patch professional_schedule_url, params: {
      professional: { professional_schedules_attributes: { "0" => {
        weekday: "saturday", active: "1", starts_at: "08:00", ends_at: "12:00",
        lunch_starts_at: "", lunch_ends_at: "", slot_duration_minutes: "60", break_duration_minutes: "0"
      } } }
    }

    saturday = professionals(:juliana).professional_schedules.find_by!(weekday: :saturday)
    assert saturday.active?
    assert_nil saturday.lunch_starts_at
  end

  test "shows the problem when the lunch is outside the working hours" do
    sign_in users(:professional_user)
    monday = professional_schedules(:juliana_monday)

    patch professional_schedule_url, params: {
      professional: { professional_schedules_attributes: { "0" => {
        id: monday.id, weekday: "monday", active: "1", starts_at: "09:00", ends_at: "12:00",
        lunch_starts_at: "13:00", lunch_ends_at: "14:00", slot_duration_minutes: "60", break_duration_minutes: "0"
      } } }
    }

    assert_response :unprocessable_entity
    assert_select "#schedule_monday [role='alert']", text: /almoço deve estar dentro do expediente/
    assert_equal "07:00", monday.reload.starts_at.strftime("%H:%M")
  end

  test "blocks patient" do
    sign_in users(:patient_user)

    get edit_professional_schedule_url

    assert_redirected_to patient_root_url
  end
end
