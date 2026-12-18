class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :record_pages, dependent: :destroy
  has_many :record_books, dependent: :destroy

  after_create :create_initial_record_book

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  validates :display_name, presence: true, length: { maximum: 50 }
  validates :email_address,
    presence: true,
    uniqueness: true,
    format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 12 }, if: -> { password.present? }

  private
    def create_initial_record_book
      record_books.create!(name: "自分の記録帳")
    end
end
