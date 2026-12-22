require "test_helper"

class RegistrationsControllerTest < ActionDispatch::IntegrationTest
  test "creates an account and signs the user in" do
    assert_difference("User.count", 1) do
      post registrations_path, params: {
        user: {
          display_name: "New member",
          email_address: "new-member@example.com",
          password: "secure-password-12"
        }
      }
    end

    user = User.find_by!(email_address: "new-member@example.com")
    assert_not_equal "secure-password-12", user.password_digest
    assert user.authenticate("secure-password-12")
    assert cookies[:session_id]
    assert_redirected_to account_path
  end

  test "rejects an already registered email address" do
    assert_no_difference("User.count") do
      post registrations_path, params: {
        user: {
          display_name: "Another name",
          email_address: users(:one).email_address,
          password: "secure-password-12"
        }
      }
    end

    assert_response :unprocessable_entity
    assert_select '[role="alert"]'
  end

  test "allows a display name already used by another account" do
    assert_difference("User.count", 1) do
      post registrations_path, params: {
        user: {
          display_name: users(:one).display_name,
          email_address: "same-name@example.com",
          password: "secure-password-12"
        }
      }
    end

    assert_redirected_to account_path
  end
end
