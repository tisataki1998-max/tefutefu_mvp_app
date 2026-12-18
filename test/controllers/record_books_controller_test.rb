require "test_helper"

class RecordBooksControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in_as(@user)
  end

  test "creates a record book for the current user" do
    assert_difference("RecordBook.count", 1) do
      post record_books_path, params: { record_book: { name: "旅の記録" } }
    end

    record_book = RecordBook.find_by!(user: @user, name: "旅の記録")
    assert_redirected_to notebook_path(record_book_id: record_book.id)
  end

  test "ignores a forged user_id and creates the record book for the current user" do
    assert_difference("RecordBook.count", 1) do
      post record_books_path, params: {
        record_book: { name: "他人の帳", user_id: users(:two).id }
      }
    end

    record_book = RecordBook.find_by!(name: "他人の帳")
    assert_equal @user, record_book.user
  end

  test "requires authentication" do
    sign_out

    get new_record_book_path

    assert_redirected_to new_session_path
  end
end
