class RecordPage < ApplicationRecord
  PAPER_STYLES = %w[ blank grid dot line ].freeze
  VISIBILITIES = %w[ private link public ].freeze
  ELEMENT_TYPES = %w[ text image tape sticker ].freeze
  TAPE_VARIANTS = %w[ pink yellow stripe ].freeze
  TAG_LIMIT = 10
  TAG_LENGTH_LIMIT = 30
  MAX_EDITOR_DATA_BYTES = 65_536
  IMAGE_SIZE_LIMIT = 5.megabytes
  IMAGE_LIMIT = 10
  IMAGE_CONTENT_TYPES = %w[ image/jpeg image/png image/webp ].freeze

  attr_accessor :editor_data_json, :tag_list

  belongs_to :user
  belongs_to :record_book
  has_many_attached :images

  before_validation :assign_default_record_book
  before_validation :deserialize_editor_data
  before_validation :normalize_tag_list
  before_validation :sync_body_from_editor_data

  validates :record_date, presence: true
  validates :body, presence: true, length: { maximum: 1000 }
  validates :paper_style, inclusion: { in: PAPER_STYLES }
  validates :visibility, inclusion: { in: VISIBILITIES }
  validate :record_book_belongs_to_user
  validate :editor_data_has_valid_elements
  validate :tags_are_valid
  validate :images_are_supported

  def share_token
    signed_id(purpose: :shared_record_page) if visibility == "link"
  end

  def share_path
    Rails.application.routes.url_helpers.shared_record_page_path(share_token) if share_token
  end

  private
    def deserialize_editor_data
      @invalid_editor_data_json = false
      return if editor_data_json.blank?
      unless editor_data_json.is_a?(String)
        @invalid_editor_data_json = true
        return
      end
      if editor_data_json.bytesize > MAX_EDITOR_DATA_BYTES
        @invalid_editor_data_json = true
        return
      end

      parsed = JSON.parse(editor_data_json)
      self.editor_data = parsed if parsed.is_a?(Hash)
      @invalid_editor_data_json = !parsed.is_a?(Hash)
    rescue JSON::ParserError, TypeError
      @invalid_editor_data_json = true
    end

    def normalize_tag_list
      @invalid_tag_list = false
      return if tag_list.nil?

      if tag_list.to_s.length > TAG_LIMIT * (TAG_LENGTH_LIMIT + 1)
        @invalid_tag_list = true
        return
      end

      self.tags = tag_list
        .to_s
        .split(",")
        .map { |tag| tag.strip.delete_prefix("#") }
        .reject(&:blank?)
        .uniq
    end

    def assign_default_record_book
      self.record_book ||= user&.record_books&.order(:created_at, :id)&.first
    end

    def sync_body_from_editor_data
      if editor_data_json.blank?
        self.editor_data = { "elements" => [] } if editor_data_json == "" && will_save_change_to_body?
        return
      end
      return unless editor_data.is_a?(Hash)

      elements = editor_data["elements"]
      return unless elements.is_a?(Array) && elements.any?

      self.body = elements.filter_map { |element| element["text"] if element.is_a?(Hash) }.join("\n")
    end

    def record_book_belongs_to_user
      return if record_book.blank? || record_book.user_id == user_id

      errors.add(:record_book, "は自分の記録帳を選択してください")
    end

    def editor_data_has_valid_elements
      if @invalid_editor_data_json
        errors.add(:editor_data, "の形式が正しくありません")
        return
      end

      unless editor_data.is_a?(Hash) && (editor_data.keys - [ "elements" ]).empty?
        errors.add(:editor_data, "の形式が正しくありません")
        return
      end

      elements = editor_data["elements"]
      unless elements.is_a?(Array) && elements.length <= 50
        errors.add(:editor_data, "の要素数または形式が正しくありません")
        return
      end

      elements.each { |element| validate_editor_element(element) }
    end

    def validate_editor_element(element)
      unless element.is_a?(Hash) && ELEMENT_TYPES.include?(element["type"])
        errors.add(:editor_data, "に利用できない要素があります")
        return
      end

      allowed_keys = %w[type x y width rotation text image_index variant label]
      if (element.keys - allowed_keys).any? || !valid_position?(element)
        errors.add(:editor_data, "の配置情報が正しくありません")
        return
      end

      case element["type"]
      when "text"
        unless element["text"].is_a?(String) && element["text"].length <= 1000
          errors.add(:editor_data, "の文字要素が正しくありません")
        end
      when "image"
        unless element["image_index"].is_a?(Integer) &&
            element["image_index"].between?(0, images.attachments.length - 1)
          errors.add(:editor_data, "の画像要素が正しくありません")
        end
      when "tape"
        unless TAPE_VARIANTS.include?(element["variant"])
          errors.add(:editor_data, "のテープ要素が正しくありません")
        end
      when "sticker"
        unless element["label"].is_a?(String) && element["label"].length <= 40
          errors.add(:editor_data, "のシール要素が正しくありません")
        end
      end
    end

    def valid_position?(element)
      x = element["x"]
      y = element["y"]
      width = element["width"]
      rotation = element.fetch("rotation", 0)

      [ x, y, width, rotation ].all? { |value| value.is_a?(Numeric) && value.finite? } &&
        x.between?(0, 100) &&
        y.between?(0, 100) &&
        width.between?(5, 100) &&
        rotation.between?(-180, 180)
    end

    def tags_are_valid
      if @invalid_tag_list
        errors.add(:tags, "は30文字以内のタグを10個まで設定できます")
        return
      end

      return if tags.is_a?(Array) &&
        tags.length <= TAG_LIMIT &&
        tags.all? { |tag| tag.is_a?(String) && tag.length <= TAG_LENGTH_LIMIT }

      errors.add(:tags, "は30文字以内のタグを10個まで設定できます")
    end

    def images_are_supported
      return unless images.attached?

      if images.attachments.length > IMAGE_LIMIT
        errors.add(:images, "は10枚まで添付できます")
      end

      images.each do |image|
        unless IMAGE_CONTENT_TYPES.include?(image.blob.content_type)
          errors.add(:images, "はJPEG、PNG、WebP形式のみ利用できます")
        end
        if image.blob.byte_size > IMAGE_SIZE_LIMIT
          errors.add(:images, "は1枚あたり5MB以下にしてください")
        end
      end
    end
end
