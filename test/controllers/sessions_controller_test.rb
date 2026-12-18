require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  setup { @user = users(:one) }

  test "new" do
    get new_session_path
    assert_response :success
    assert_select "h1", "おかえりなさい。"
  end

  test "create with valid credentials" do
    post session_path, params: { email_address: @user.email_address, password: "secure-password-12" }

    assert_redirected_to account_path
    assert cookies[:session_id]
  end

  test "create with invalid credentials" do
    post session_path, params: { email_address: @user.email_address, password: "wrong" }

    assert_response :unprocessable_entity
    assert_select '[role="alert"]', "メールアドレスまたはパスワードを確認してください。"
    assert_nil cookies[:session_id]
  end

  test "destroy" do
    sign_in_as(@user)

    delete session_path

    assert_redirected_to new_session_path
    assert_empty cookies[:session_id]
    assert_not Session.exists?(user: @user)
  end

  test "redirects an authenticated user away from the login form" do
    sign_in_as(@user)

    get new_session_path

    assert_redirected_to account_path
  end
end
