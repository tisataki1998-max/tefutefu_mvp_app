require "securerandom"

module RecordTestHelper
  DEFAULT_TEST_PASSWORD = "secure-password-12"

  def create_test_user(email_address: nil, display_name: "テストユーザー", password: DEFAULT_TEST_PASSWORD, **attrs)
    email_address ||= "user-#{SecureRandom.hex(6)}@example.com"
    User.create!(
      email_address: email_address,
      display_name: display_name,
      password: password,
      **attrs
    )
  end

  def create_test_record_book(user:, name: nil, **attrs)
    name ||= "記録帳-#{SecureRandom.hex(4)}"
    user.record_books.create!(name: name, **attrs)
  end

  def create_test_record_page(user:, record_book: nil, record_date: Date.new(2026, 12, 16), body: "テストの記録", **attrs)
    record_book ||= user.record_books.order(:created_at, :id).first || create_test_record_book(user: user)
    user.record_pages.create!(
      record_book: record_book,
      record_date: record_date,
      body: body,
      **attrs
    )
  end
end
