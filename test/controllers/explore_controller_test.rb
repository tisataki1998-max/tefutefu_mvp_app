require "test_helper"

class ExploreControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as(users(:one))
  end

  test "shows only publicly shared records and supports tag filtering" do
    record_pages(:one).update!(
      body: "公開された喫茶店の記録",
      visibility: "public",
      tags: [ "喫茶店" ]
    )
    record_pages(:two).update!(
      body: "別の公開記録",
      visibility: "public",
      tags: [ "喫茶店" ]
    )
    users(:one).record_pages.create!(
      record_date: Date.current,
      body: "自分だけの秘密",
      visibility: "private",
      tags: [ "喫茶店" ]
    )
    users(:two).record_pages.create!(
      record_date: Date.current,
      body: "専用リンクの記録",
      visibility: "link",
      tags: [ "喫茶店" ]
    )

    get explore_path(tag: "喫茶店")

    assert_response :success
    assert_includes response.body, "公開された喫茶店の記録"
    assert_includes response.body, "別の公開記録"
    assert_not_includes response.body, "自分だけの秘密"
    assert_not_includes response.body, "専用リンクの記録"
  end

  test "orders public records by date and creation time" do
    date = Date.new(2024, 5, 10)
    older = users(:one).record_pages.create!(
      record_date: date,
      body: "同日の先の公開記録",
      visibility: "public",
      created_at: Time.zone.local(2024, 5, 10, 9)
    )
    newer = users(:one).record_pages.create!(
      record_date: date,
      body: "同日の後の公開記録",
      visibility: "public",
      created_at: Time.zone.local(2024, 5, 10, 10)
    )

    get explore_path

    assert_response :success
    assert_operator response.body.index(newer.body), :<, response.body.index(older.body)
    assert_select ".explore-grid .explore-card"
  end

  test "paginates public records" do
    21.times do |index|
      users(:one).record_pages.create!(
        record_date: Date.current - index,
        body: "公開記録 #{index}",
        visibility: "public"
      )
    end

    get explore_path

    assert_response :success
    assert_select ".explore-grid .explore-card", count: ExploreController::PAGE_SIZE
    assert_select "a[href*='page=2']", text: "古い記録"

    get explore_path(page: 2)

    assert_response :success
    assert_includes response.body, "公開記録 20"
  end

  test "rejects malformed search parameters" do
    get explore_path(q: [ "not", "a", "string" ])

    assert_response :bad_request
  end
end
