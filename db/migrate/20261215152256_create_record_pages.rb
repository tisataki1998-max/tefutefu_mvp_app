class CreateRecordPages < ActiveRecord::Migration[8.1]
  def change
    create_table :record_pages do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.date :record_date, null: false
      t.text :body, null: false

      t.timestamps
    end

    add_index :record_pages, [ :user_id, :record_date ]
    add_check_constraint :record_pages,
      "char_length(body) <= 1000",
      name: "record_pages_body_length_limit"
  end
end
