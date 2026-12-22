class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[ new create ]
  before_action :redirect_authenticated_user, only: %i[ new create ]
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> {
    redirect_to new_session_path, alert: "しばらく時間をおいてから、もう一度お試しください。"
  }

  def new
  end

  def create
    if user = User.authenticate_by(params.permit(:email_address, :password))
      destination = after_authentication_url
      start_new_session_for user
      redirect_to destination
    else
      flash.now[:alert] = "メールアドレスまたはパスワードを確認してください。"
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    terminate_session
    redirect_to new_session_path, status: :see_other
  end

  private
    def redirect_authenticated_user
      redirect_to account_path if authenticated?
  end
end
