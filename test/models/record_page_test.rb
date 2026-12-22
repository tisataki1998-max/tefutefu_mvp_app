require "test_helper"

class RecordPageTest < ActiveSupport::TestCase
  test "requires a date and a body of at most 1000 characters" do
    record_page = RecordPage.new(user: users(:one), record_date: Date.current, body: "a" * 1000)
    assert_difference("RecordPage.count", 1) do
      assert record_page.save
    end
    assert_equal 1000, record_page.reload.body.length

    record_page.body = "a" * 1001
    assert_not record_page.valid?
    assert_includes record_page.errors.attribute_names, :body

    record_page.record_date = nil
    record_page.body = ""
    assert_not record_page.valid?
    assert_includes record_page.errors.attribute_names, :record_date
    assert_includes record_page.errors.attribute_names, :body
  end

  test "allows past dates and multiple records on the same date" do
    date = Date.new(2000, 1, 1)

    assert_difference("RecordPage.count", 2) do
      2.times do |index|
        users(:one).record_pages.create!(record_date: date, body: "記録 #{index}")
      end
    end
  end

  test "validates paper_style, visibility, and ownership of record_book" do
    record_page = RecordPage.new(
      user: users(:one),
      record_book: record_books(:two),
      record_date: Date.current,
      body: "テスト",
      paper_style: "invalid_style",
      visibility: "invalid_visibility"
    )

    assert_not record_page.valid?
    assert_includes record_page.errors.attribute_names, :record_book
    assert_includes record_page.errors.attribute_names, :paper_style
    assert_includes record_page.errors.attribute_names, :visibility
  end

  test "generates share_token and share_path only for link visibility" do
    private_page = create_test_record_page(user: users(:one), visibility: "private")
    assert_nil private_page.share_token
    assert_nil private_page.share_path

    link_page = create_test_record_page(user: users(:one), visibility: "link")
    assert_not_nil link_page.share_token
    assert_includes link_page.share_path, link_page.share_token
  end

  test "normalizes tag_list and enforces tag count and length limits" do
    page = create_test_record_page(user: users(:one), tag_list: " #日記, カフェ , 日記,  ")
    assert_equal %w[ 日記 カフェ ], page.tags

    too_many_tags = (1..11).map { |i| "tag#{i}" }.join(",")
    page.tag_list = too_many_tags
    assert_not page.valid?
    assert_includes page.errors.attribute_names, :tags

    page.tag_list = "a" * 31
    assert_not page.valid?
    assert_includes page.errors.attribute_names, :tags
  end

  test "parses editor_data_json and rejects malformed editor_data_json" do
    valid_json = {
      elements: [
        { type: "text", x: 10, y: 20, width: 50, rotation: 0, text: "本文テキスト" }
      ]
    }.to_json

    page = create_test_record_page(user: users(:one), editor_data_json: valid_json, body: "fallback")
    assert_equal "本文テキスト", page.body
    assert_equal 1, page.editor_data["elements"].length

    invalid_page = RecordPage.new(
      user: users(:one),
      record_book: record_books(:one),
      record_date: Date.current,
      body: "テスト",
      editor_data_json: "{invalid"
    )
    assert_not invalid_page.valid?
    assert_includes invalid_page.errors.attribute_names, :editor_data
  end
end
