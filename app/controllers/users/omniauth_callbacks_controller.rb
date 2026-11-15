class Users::OmniauthCallbacksController < Devise::OmniauthCallbacksController
  def google_oauth2
    auth = request.env["omniauth.auth"]

    unless auth.info.email_verified
      return redirect_to new_user_session_path, alert: t("flash.google.unverified_email")
    end

    user = User.find_by(provider: auth.provider, uid: auth.uid) || User.find_by(email: auth.info.email)

    if user
      user.update!(provider: auth.provider, uid: auth.uid) if user.uid.blank?
      return sign_in_and_redirect user, event: :authentication
    end

    role = request.env["omniauth.params"].to_h["role"]

    if role.blank?
      return redirect_to new_user_registration_path, alert: t("flash.google.choose_account_type")
    end

    session[:sign_up_data] = {
      "role" => role == "professional" ? "professional" : "patient",
      "full_name" => auth.info.name,
      "email" => auth.info.email,
      "provider" => auth.provider,
      "uid" => auth.uid
    }
    redirect_to profile_users_registration_path
  end

  def failure
    redirect_to new_user_session_path, alert: t("flash.google.failed")
  end
end
