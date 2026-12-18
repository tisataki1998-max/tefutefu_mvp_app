require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "downcases and strips email_address" do
    user = User.new(email_address: " DOWNCASED@EXAMPLE.COM ")
    assert_equal("downcased@example.com", user.email_address)
  end

  test "requires a valid email address, display name, and a 12-character password" do
    user = User.new(
      email_address: "not-an-email",
      display_name: "",
      password: "too-short"
    )

    assert_not user.valid?
    assert_includes user.errors.attribute_names, :email_address
    assert_includes user.errors.attribute_names, :display_name
    assert_includes user.errors.attribute_names, :password
  end

  test "allows duplicate display names" do
    user = User.new(
      email_address: "another@example.com",
      display_name: users(:one).display_name,
      password: "secure-password-12"
    )

    assert_predicate user, :valid?
  end

  test "rejects blank email_address and duplicate email_address after normalization" do
    blank_user = User.new(email_address: " ", display_name: "Blank", password: RecordTestHelper::DEFAULT_TEST_PASSWORD)
    assert_not blank_user.valid?
    assert_includes blank_user.errors.attribute_names, :email_address

    duplicate = User.new(
      email_address: " #{users(:one).email_address.upcase} ",
      display_name: "Duplicate",
      password: RecordTestHelper::DEFAULT_TEST_PASSWORD
    )
    assert_not duplicate.valid?
    assert_includes duplicate.errors.attribute_names, :email_address
  end

  test "enforces display_name maximum length of 50 characters" do
    valid_user = User.new(
      email_address: "len50@example.com",
      display_name: "a" * 50,
      password: RecordTestHelper::DEFAULT_TEST_PASSWORD
    )
    assert_predicate valid_user, :valid?

    invalid_user = User.new(
      email_address: "len51@example.com",
      display_name: "a" * 51,
      password: RecordTestHelper::DEFAULT_TEST_PASSWORD
    )
    assert_not invalid_user.valid?
    assert_includes invalid_user.errors.attribute_names, :display_name
  end

  test "authenticates with valid password and allows updating profile without changing password" do
    user = users(:one)
    assert_equal user, user.authenticate(RecordTestHelper::DEFAULT_TEST_PASSWORD)
    assert_not user.authenticate("wrong-password-12")

    assert user.update(display_name: "Updated Name")
    assert_equal "Updated Name", user.reload.display_name
  end

  test "creates an initial record book after user creation" do
    user = create_test_user(display_name: "New Owner")

    assert_equal 1, user.record_books.count
    assert_equal "自分の記録帳", user.record_books.first.name
  end

  test "destroys associated sessions, record books, and record pages when destroyed" do
    user = create_test_user
    user.sessions.create!
    create_test_record_page(user: user)

    assert_difference([ "Session.count", "RecordBook.count", "RecordPage.count" ], -1) do
      user.destroy!
    end
  end
end
