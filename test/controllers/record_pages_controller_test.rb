require "test_helper"

class RecordPagesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in_as(@user)
  end

  test "lists only the current user's records in date and creation order" do
    older_on_same_date = nil
    newer_on_same_date = nil
    same_date = Date.new(2024, 5, 10)

    travel_to Time.zone.local(2024, 5, 10, 9) do
      older_on_same_date = @user.record_pages.create!(record_date: same_date, body: "同日の先の記録")
    end
    travel_to Time.zone.local(2024, 5, 10, 10) do
      newer_on_same_date = @user.record_pages.create!(record_date: same_date, body: "同日の後の記録")
    end
    @user.record_pages.create!(record_date: same_date + 1.day, body: "次の日の記録")
    record_pages(:two).update!(body: "他の人の記録")

    get record_pages_path

    assert_response :success
    assert_includes response.body, "次の日の記録"
    assert_includes response.body, "同日の後の記録"
    assert_includes response.body, "同日の先の記録"
    assert_not_includes response.body, "他の人の記録"
    assert_operator response.body.index("次の日の記録"), :<, response.body.index("同日の後の記録")
    assert_operator response.body.index("同日の後の記録"), :<, response.body.index("同日の先の記録")
    assert_equal older_on_same_date.record_date, newer_on_same_date.record_date
  end

  test "new record form defaults the date to today" do
    get new_record_page_path

    assert_response :success
    assert_select "input[name='record_page[record_date]'][value=?]", Date.current.to_s
    assert_select "form.record-page-form[enctype='multipart/form-data']"
    assert_select "#record-page-editor-root[data-record-page-editor-root]"
    assert_select "script[src*='record_page_editor'][defer]"
  end

  test "new record form uses the requested notebook date" do
    get new_record_page_path(record_date: "2024-05-10")

    assert_response :success
    assert_select "input[name='record_page[record_date]'][value='2024-05-10']"
  end

  test "rejects an invalid requested record date" do
    get new_record_page_path(record_date: "2024-02-31")

    assert_response :bad_request
  end

  test "creates a record for the current user even if user_id is submitted" do
    assert_difference("RecordPage.count", 1) do
      post record_pages_path, params: {
        record_page: {
          record_date: "2001-02-03",
          body: "保存した記録",
          user_id: users(:two).id
        }
      }
    end

    record_page = RecordPage.find_by!(body: "保存した記録")
    assert_equal @user, record_page.user
    assert_equal Date.new(2001, 2, 3), record_page.record_date
    assert_redirected_to record_page_path(record_page)
  end

  test "does not allow creating a record in another user's record book" do
    assert_no_difference("RecordPage.count") do
      post record_pages_path, params: {
        record_page: {
          record_book_id: users(:two).record_books.first.id,
          record_date: Date.current.to_s,
          body: "他人の記録帳への登録"
        }
      }
    end

    assert_response :not_found
  end

  test "persists the page editor layout and restores it when reopening edit" do
    editor_data = {
      elements: [
        { type: "text", text: "配置した文章", x: 12, y: 18, width: 65, rotation: 0 },
        { type: "tape", variant: "yellow", x: 4, y: 3, width: 30, rotation: -4 }
      ]
    }

    assert_difference("RecordPage.count", 1) do
      post record_pages_path, params: {
        record_page: {
          record_book_id: @user.record_books.first.id,
          record_date: "2025-03-04",
          editor_data_json: JSON.generate(editor_data),
          paper_style: "dot",
          visibility: "private",
          tag_list: "読書, 日々"
        }
      }
    end

    record_page = RecordPage.order(:id).last
    assert_equal editor_data.deep_stringify_keys, record_page.editor_data
    assert_equal "配置した文章", record_page.body
    assert_equal %w[読書 日々], record_page.tags

    get edit_record_page_path(record_page)

    assert_response :success
    root = css_select("#record-page-editor-root[data-record-page-editor-root]").first
    assert root
    assert_equal "dot", root["data-paper-style"]
    assert_equal editor_data.deep_stringify_keys["elements"], JSON.parse(root["data-initial-elements"])
    assert_select "input[name='record_page[paper_style]'][value='dot'][checked]"
  end

  test "does not save invalid input and preserves it in the form" do
    assert_no_difference("RecordPage.count") do
      post record_pages_path, params: {
        record_page: {
          record_date: "",
          body: ""
        }
      }
    end

    assert_response :unprocessable_entity
    assert_select '[role="alert"]', /記録日を入力/
    assert_select '[role="alert"]', /本文を入力/
  end

  test "does not save a body longer than 1000 characters" do
    assert_no_difference("RecordPage.count") do
      post record_pages_path, params: {
        record_page: {
          record_date: Date.current.to_s,
          body: "a" * 1001
        }
      }
    end

    assert_response :unprocessable_entity
    assert_select '[role="alert"]', /1,000文字以内/
    assert_select "textarea[name='record_page[body]']", text: "a" * 1001
  end

  test "shows and updates a record including its date" do
    record_page = record_pages(:one)

    get record_page_path(record_page)

    assert_response :success
    assert_select "time[datetime=?]", record_page.record_date.iso8601
    assert_select ".record-page-canvas__text", text: record_page.body

    patch record_page_path(record_page), params: {
      record_page: {
        record_date: "2002-03-04",
        body: "更新した記録"
      }
    }

    assert_redirected_to record_page_path(record_page)
    assert_equal Date.new(2002, 3, 4), record_page.reload.record_date
    assert_equal "更新した記録", record_page.body
  end

  test "keeps submitted edit values when validation fails" do
    record_page = record_pages(:one)

    patch record_page_path(record_page), params: {
      record_page: {
        record_date: "",
        body: "入力した本文"
      }
    }

    assert_response :unprocessable_entity
    assert_select "textarea[name='record_page[body]']", text: "入力した本文"
    assert_select '[role="alert"]', /記録日を入力/
    assert_equal "MyText", record_page.reload.body
  end

  test "shows delete confirmation and allows cancellation without deleting" do
    record_page = record_pages(:one)

    assert_no_difference("RecordPage.count") do
      get confirm_destroy_record_page_path(record_page)
    end

    assert_response :success
    assert_select "h1", "この記録を削除しますか？"
    assert_select "form[action=?] input[name='_method'][value='delete']", record_page_path(record_page)
    assert_select "a[href=?]", record_page_path(record_page), text: "削除せずに戻る"

    get record_page_path(record_page)

    assert_response :success
    assert RecordPage.exists?(record_page.id)
  end

  test "deletes a record after the confirmation page" do
    record_page = record_pages(:one)
    get confirm_destroy_record_page_path(record_page)

    assert_difference("RecordPage.count", -1) do
      delete record_page_path(record_page)
    end

    assert_redirected_to record_pages_path
    assert_not RecordPage.exists?(record_page.id)
  end

  test "returns not found for another user's record in every member action" do
    record_page = record_pages(:two)
    original_body = record_page.body

    get record_page_path(record_page)
    assert_response :not_found

    get edit_record_page_path(record_page)
    assert_response :not_found

    get confirm_destroy_record_page_path(record_page)
    assert_response :not_found

    patch record_page_path(record_page), params: {
      record_page: { record_date: Date.current.to_s, body: "改ざん" }
    }
    assert_response :not_found

    delete record_page_path(record_page)
    assert_response :not_found

    assert_equal original_body, record_page.reload.body
  end

  test "requires authentication for record pages" do
    sign_out

    get record_pages_path
    assert_redirected_to new_session_path

    get new_record_page_path
    assert_redirected_to new_session_path

    get record_page_path(record_pages(:one))
    assert_response :not_found

    get edit_record_page_path(record_pages(:one))
    assert_redirected_to new_session_path

    get confirm_destroy_record_page_path(record_pages(:one))
    assert_redirected_to new_session_path

    post record_pages_path, params: {
      record_page: { record_date: Date.current.to_s, body: "未認証" }
    }
    assert_redirected_to new_session_path

    patch record_page_path(record_pages(:one)), params: {
      record_page: { record_date: Date.current.to_s, body: "未認証" }
    }
    assert_redirected_to new_session_path

    delete record_page_path(record_pages(:one))
    assert_redirected_to new_session_path
  end

  test "renders user-provided HTML as text" do
    record_page = record_pages(:one)
    record_page.update!(body: "<script>alert(1)</script>")

    get record_page_path(record_page)

    assert_response :success
    assert_select ".record-page__body script", count: 0
    assert_includes response.body, "&lt;script&gt;alert(1)&lt;/script&gt;"
  end

  test "allows public records without exposing private records" do
    public_page = record_pages(:one)
    public_page.update!(body: "全体公開の記録", visibility: "public")
    private_page = record_pages(:two)
    private_page.update!(body: "非公開の記録", visibility: "private")
    sign_out

    get record_page_path(public_page)
    assert_response :success
    assert_includes response.body, "全体公開の記録"

    get record_page_path(private_page)
    assert_response :not_found
  end

  test "serves link-shared records only while the signed link remains enabled" do
    record_page = record_pages(:one)
    record_page.update!(body: "リンク共有の記録", visibility: "link")
    signed_id = record_page.signed_id(purpose: :shared_record_page)
    sign_out

    get shared_record_page_path(signed_id)
    assert_response :success
    assert_includes response.body, "リンク共有の記録"

    record_page.update!(visibility: "private")
    get shared_record_page_path(signed_id)
    assert_response :not_found

    get shared_record_page_path("invalid-signature")
    assert_response :not_found
  end

  test "serves attached images only to the owner or public viewers" do
    record_page = record_pages(:one)
    record_page.images.attach(
      io: StringIO.new("test image bytes"),
      filename: "page.png",
      content_type: "image/png"
    )
    attachment = record_page.images_attachments.first

    get record_page_image_path(record_page, attachment)
    assert_response :success

    sign_out
    get record_page_image_path(record_page, attachment)
    assert_response :not_found

    sign_in_as(users(:two))
    get record_page_image_path(record_page, attachment)
    assert_response :not_found

    record_page.update!(visibility: "public")
    get record_page_image_path(record_page, attachment)
    assert_response :success
  end
end
