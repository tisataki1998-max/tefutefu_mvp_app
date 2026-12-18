require "test_helper"

class AccountsControllerTest < ActionDispatch::IntegrationTest
  test "requires authentication" do
    get account_path

    assert_redirected_to new_session_path
  end

  test "shows the signed-in user's account" do
    sign_in_as(users(:one))

    get account_path, params: { user_id: users(:two).id }

    assert_response :success
    assert_select ".account-card__name", "One"
    assert_select ".account-card__email", "one@example.com"
    assert_select ".account-card__name", { text: "Two", count: 0 }
    assert_select "a[href=?]", timeline_path, text: "タイムライン"
  end
end
