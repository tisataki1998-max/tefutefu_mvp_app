class AddRecordBooksAndPageEditor < ActiveRecord::Migration[8.1]
  def up
    create_table :record_books do |t|
      t.references :user, null: false, foreign_key: true
      t.string :name, null: false

      t.timestamps
    end
    add_index :record_books, [ :user_id, :name ], unique: true

    add_reference :record_pages, :record_book, foreign_key: true, index: true
    add_column :record_pages, :editor_data, :jsonb, null: false, default: { "elements" => [] }
    add_column :record_pages, :paper_style, :string, null: false, default: "grid"
    add_column :record_pages, :visibility, :string, null: false, default: "private"
    add_column :record_pages, :tags, :string, array: true, null: false, default: []

    execute <<~SQL
      INSERT INTO record_books (user_id, name, created_at, updated_at)
      SELECT id, '自分の記録帳', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
      FROM users
    SQL

    execute <<~SQL
      UPDATE record_pages
      SET record_book_id = record_books.id
      FROM record_books
      WHERE record_pages.user_id = record_books.user_id
    SQL

    change_column_null :record_pages, :record_book_id, false

    add_check_constraint :record_pages,
      "paper_style IN ('blank', 'grid', 'dot', 'line')",
      name: "record_pages_paper_style_valid"
    add_check_constraint :record_pages,
      "visibility IN ('private', 'link', 'public')",
      name: "record_pages_visibility_valid"
  end

  def down
    remove_check_constraint :record_pages, name: "record_pages_visibility_valid"
    remove_check_constraint :record_pages, name: "record_pages_paper_style_valid"
    remove_column :record_pages, :tags
    remove_column :record_pages, :visibility
    remove_column :record_pages, :paper_style
    remove_column :record_pages, :editor_data
    remove_reference :record_pages, :record_book, foreign_key: true, index: true
    drop_table :record_books
  end
end
