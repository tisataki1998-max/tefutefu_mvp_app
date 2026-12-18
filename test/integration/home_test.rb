require "test_helper"

class HomeTest < ActionDispatch::IntegrationTest
  test "root page responds successfully" do
    get root_path

    assert_response :success
    assert_select "html[lang=ja]"
    assert_select "h1", /きょうのことを/
    assert_select "section#features article.feature-card", count: 3
    assert_select "a.button[href=?]", new_registration_path, count: 1
    assert_select "a[href=?]", new_session_path, count: 1
    assert_select "section#getting-started h2", /自分の記録帳をはじめましょう/
    assert_select "p.availability", /過去の日付/
  end

  test "signed-in users can open the new record form from the homepage" do
    sign_in_as(users(:one))

    get root_path

    assert_response :success
    assert_select "a.button[href=?]", new_record_page_path, count: 1
    assert_select "a[href=?]", new_registration_path, count: 0
  end
end
