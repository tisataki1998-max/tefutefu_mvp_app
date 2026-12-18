require "test_helper"

class UserFlowsTest < ActionDispatch::IntegrationTest
  test "user can sign up, create, view, edit, and delete a record page, then sign out" do
    post registrations_path, params: {
      user: {
        display_name: "フロー確認ユーザー",
        email_address: "flow-user@example.com",
        password: RecordTestHelper::DEFAULT_TEST_PASSWORD
      }
    }
    assert_redirected_to account_path

    assert_difference("RecordPage.count", 1) do
      post record_pages_path, params: {
        record_page: {
          record_date: "2026-12-18",
          body: "最初の記録",
          paper_style: "grid",
          visibility: "private",
          tag_list: "散歩, 記録"
        }
      }
    end

    created_page = RecordPage.order(:id).last
    assert_redirected_to record_page_path(created_page)

    get timeline_path
    assert_response :success
    assert_includes response.body, "最初の記録"

    get notebook_path(date: "2026-12-18")
    assert_response :success
    assert_includes response.body, "最初の記録"

    patch record_page_path(created_page), params: {
      record_page: {
        body: "更新した記録",
        visibility: "public"
      }
    }
    assert_redirected_to record_page_path(created_page)
    assert_equal "更新した記録", created_page.reload.body
    assert_equal "public", created_page.visibility

    get confirm_destroy_record_page_path(created_page)
    assert_response :success

    assert_difference("RecordPage.count", -1) do
      delete record_page_path(created_page)
    end
    assert_redirected_to record_pages_path

    delete session_path
    assert_redirected_to new_session_path
  end

  test "returns not found when accessing a non-existent record page" do
    sign_in_as(users(:one))

    get record_page_path(id: 999_999_999)
    assert_response :not_found
  end
end
