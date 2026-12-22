require "test_helper"

class NotebookControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in_as(@user)
  end

  test "shows monthly counts for only the current user's records" do
    date = Date.new(2025, 2, 2)
    @user.record_pages.create!(record_date: date, body: "2月の記録その1")
    @user.record_pages.create!(record_date: date + 1.day, body: "2月の記録その2")
    record_pages(:two).update!(record_date: date + 2.days, body: "他の人の記録")

    get notebook_path(year: 2025)

    assert_response :success
    assert_select "a.notebook-month-card[href=?]",
      notebook_path(record_book_id: @user.record_books.first.id, year: 2025, month: 2),
      text: /2月.*2件の記録/
    assert_not_includes response.body, "他の人の記録"
  end

  test "shows real record counts on the monthly calendar" do
    date = Date.new(2024, 5, 10)
    @user.record_pages.create!(record_date: date, body: "同日の記録1")
    @user.record_pages.create!(record_date: date, body: "同日の記録2")
    record_pages(:two).update!(record_date: date, body: "別ユーザーの記録")

    get notebook_path(year: date.year, month: date.month)

    assert_response :success
    assert_select "a.notebook-calendar__day[href=?]",
      notebook_path(record_book_id: @user.record_books.first.id, date: date.iso8601),
      text: /10.*2件/
    assert_not_includes response.body, "別ユーザーの記録"
  end

  test "shows a selected day's records newest first and only for the current user" do
    date = Date.new(2024, 5, 10)
    older = @user.record_pages.create!(
      record_date: date,
      body: "同日の古い記録",
      created_at: Time.zone.local(2024, 5, 10, 9)
    )
    newer = @user.record_pages.create!(
      record_date: date,
      body: "同日の新しい記録",
      created_at: Time.zone.local(2024, 5, 10, 10)
    )
    record_pages(:two).update!(record_date: date, body: "他の人の日記")

    get notebook_path(date: date.iso8601)

    assert_response :success
    assert_includes response.body, older.body
    assert_includes response.body, newer.body
    assert_not_includes response.body, "他の人の日記"
    assert_operator response.body.index(newer.body), :<, response.body.index(older.body)
    assert_select "a[href=?]",
      new_record_page_path(record_book_id: @user.record_books.first.id, record_date: date.iso8601),
      text: "この日に記録をつける"
  end

  test "rejects invalid date and period parameters" do
    get notebook_path(date: "not-a-date")
    assert_response :bad_request

    get notebook_path(year: "2025", month: "13")
    assert_response :bad_request

    get notebook_path(date: "2025-02-01", year: "2025")
    assert_response :bad_request
  end

  test "requires authentication" do
    sign_out

    get notebook_path

    assert_redirected_to new_session_path
  end

  test "does not allow selecting another user's record book" do
    get notebook_path(record_book_id: users(:two).record_books.first.id)

    assert_response :not_found
  end

  test "provides a notebook link from the account page" do
    get account_path

    assert_response :success
    assert_select "a[href=?]", notebook_path, text: "記録帳"
  end
end
