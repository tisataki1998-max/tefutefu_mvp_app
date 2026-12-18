require "test_helper"

class TimelineControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in_as(@user)
  end

  test "shows the current user's records, author, owner label, and detail link" do
    record_page = record_pages(:one)
    record_pages(:two).update!(body: "別の利用者の非公開記録")

    get timeline_path

    assert_response :success
    assert_select "h1", "タイムライン"
    assert_select "a[href=?]", timeline_path, text: "タイムライン"
    assert_select ".record-page-card__author", "One"
    assert_select ".record-page-card__owner", "自分"
    assert_select ".record-page__body", text: record_page.body
    assert_select "a[href=?]", record_page_path(record_page), text: "詳細を見る"
    assert_not_includes response.body, "別の利用者の非公開記録"
  end

  test "orders the current user's records by record date and creation time" do
    @user.record_pages.delete_all
    same_date = Date.new(2024, 5, 10)

    travel_to Time.zone.local(2024, 5, 10, 9) do
      @user.record_pages.create!(record_date: same_date, body: "同日の先の記録")
    end
    travel_to Time.zone.local(2024, 5, 10, 10) do
      @user.record_pages.create!(record_date: same_date, body: "同日の後の記録")
    end
    @user.record_pages.create!(record_date: same_date + 1.day, body: "新しい日付の記録")

    get timeline_path

    assert_response :success
    assert_operator response.body.index("新しい日付の記録"), :<, response.body.index("同日の後の記録")
    assert_operator response.body.index("同日の後の記録"), :<, response.body.index("同日の先の記録")
  end

  test "paginates without loading the complete record list" do
    @user.record_pages.delete_all
    21.times do |index|
      @user.record_pages.create!(record_date: Date.current - index, body: "Timeline entry #{index}")
    end

    get timeline_path

    assert_response :success
    assert_includes response.body, "Timeline entry 0"
    assert_not_includes response.body, "Timeline entry 20"
    assert_select "a[href=?]", timeline_path(page: 2), text: "古い記録"

    get timeline_path(page: 2)

    assert_response :success
    assert_includes response.body, "Timeline entry 20"
    assert_select "a[href=?]", timeline_path(page: 1), text: "新しい記録"
  end

  test "rejects invalid page numbers" do
    get timeline_path(page: "not-a-number")

    assert_response :bad_request
  end

  test "requires authentication" do
    sign_out

    get timeline_path

    assert_redirected_to new_session_path
  end
end
