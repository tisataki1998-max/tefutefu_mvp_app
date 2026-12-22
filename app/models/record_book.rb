class RecordBook < ApplicationRecord
  belongs_to :user
  has_many :record_pages, dependent: :destroy

  normalizes :name, with: ->(name) { name.strip }

  validates :name, presence: true, length: { maximum: 50 }
  validates :name, uniqueness: { scope: :user_id }
end
