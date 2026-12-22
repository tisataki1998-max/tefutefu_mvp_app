require "test_helper"

class RecordBookTest < ActiveSupport::TestCase
  test "strips whitespace from name and requires presence within 50 characters" do
    book = users(:one).record_books.new(name: "  旅行ノート  ")
    assert_predicate book, :valid?
    assert_equal "旅行ノート", book.name

    blank_book = users(:one).record_books.new(name: "   ")
    assert_not blank_book.valid?
    assert_includes blank_book.errors.attribute_names, :name

    too_long = users(:one).record_books.new(name: "a" * 51)
    assert_not too_long.valid?
    assert_includes too_long.errors.attribute_names, :name
  end

  test "enforces unique name per user while allowing same name across different users" do
    duplicate = users(:one).record_books.new(name: record_books(:one).name)
    assert_not duplicate.valid?
    assert_includes duplicate.errors.attribute_names, :name

    other_user = create_test_user
    same_name_other_user = other_user.record_books.new(name: "旅行ノート")
    users(:one).record_books.create!(name: "旅行ノート")
    assert_predicate same_name_other_user, :valid?
  end
end
