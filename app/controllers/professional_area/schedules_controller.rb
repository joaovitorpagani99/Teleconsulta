class ProfessionalArea::SchedulesController < ProfessionalArea::BaseController
  before_action :set_professional

  def edit
    @schedules = week_schedules
  end

  def update
    if @professional.update(schedule_params)
      redirect_to edit_professional_schedule_path, notice: t("flash.schedules.updated")
    else
      @schedules = week_schedules
      render "professional_area/schedules/edit", status: :unprocessable_entity
    end
  end

  private

  def set_professional
    @professional = current_user.professional
    authorize @professional, :profile?
  end

  def week_schedules
    ProfessionalSchedule::WEEKDAYS.keys.rotate(1).map do |weekday|
      @professional.professional_schedules.find { |schedule| schedule.weekday == weekday.to_s } ||
        @professional.professional_schedules.build(weekday:, **ProfessionalSchedule::NEW_DAY_DEFAULTS)
    end
  end

  def schedule_params
    params.require(:professional).permit(
      professional_schedules_attributes: %i[id weekday active starts_at ends_at lunch_starts_at lunch_ends_at slot_duration_minutes break_duration_minutes]
    )
  end
end
