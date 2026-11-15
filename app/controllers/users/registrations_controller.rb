class Users::RegistrationsController < Devise::RegistrationsController
  before_action :configure_sign_up_params, only: :create

  def new
    build_resource(sign_up_session_data)
    requested_role = params[:role].presence || session[:sign_up_data]&.dig("role")
    resource.role ||= normalize_role(requested_role) if requested_role.present?
    respond_with resource
  end

  def account
    build_resource(account_step_params)
    resource.role = normalize_role(params.dig(:user, :role))

    if resource.valid?
      session[:sign_up_data] = sign_up_session_data.merge(account_step_params.to_h).merge(role: resource.role.to_s)
      redirect_to profile_users_registration_path
    else
      render :new, status: :unprocessable_content
    end
  end

  def profile
    build_resource(sign_up_session_data)
    ensure_role_profile(resource)

    redirect_to new_user_registration_path unless session[:sign_up_data].present?
  end

  def create
    merged_params = sign_up_session_data.merge(profile_step_params.to_h)
    build_resource(merged_params)
    ensure_role_profile(resource)
    sync_profile_names(resource)
    resource.professional.published = true if resource.role == "professional"

    resource.save
    yield resource if block_given?

    if resource.persisted?
      session.delete(:sign_up_data)
      sign_up(resource_name, resource)
      redirect_to after_sign_up_path_for(resource), notice: "Conta criada com sucesso."
    else
      render :profile, status: :unprocessable_content
    end
  end

  protected

  def configure_sign_up_params
    devise_parameter_sanitizer.permit(:sign_up, keys: %i[
      full_name
      role
      patient_attributes
      professional_attributes
    ])
  end

  private

  def sign_up_session_data
    session[:sign_up_data].is_a?(Hash) ? session[:sign_up_data].deep_symbolize_keys : {}
  end

  def account_step_params
    params.require(:user).permit(:full_name, :email, :password, :password_confirmation)
  end

  def profile_step_params
    permitted = params.require(:user).permit(
      patient_attributes: %i[full_name phone birth_date],
      professional_attributes: %i[full_name phone crp specialties bio session_price_cents]
    )

    if sign_up_session_data[:role] == "patient" || sign_up_session_data[:role] == :patient
      permitted.to_h.merge(role: "patient")
    else
      permitted.to_h.merge(role: "professional")
    end
  end

  def ensure_role_profile(user)
    role = user.role.to_s

    if role == "professional"
      user.build_professional(full_name: user.full_name) unless user.professional
    else
      user.build_patient(full_name: user.full_name) unless user.patient
    end
  end

  def normalize_role(role)
    role = role.to_s
    return "professional" if role == "professional"

    "patient"
  end

  def sync_profile_names(user)
    # Keep profile names in sync with the user name when the form omits them.
    user.patient.full_name = user.full_name if user.patient && user.patient.full_name.blank?
    user.professional.full_name = user.full_name if user.professional && user.professional.full_name.blank?
  end
end
