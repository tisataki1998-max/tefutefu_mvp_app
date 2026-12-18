class RecordPagesController < ApplicationController
  allow_unauthenticated_access only: %i[ show shared ]
  before_action :resume_session, only: %i[ show shared ]
  before_action :set_record_page, only: %i[ edit update confirm_destroy destroy ]
  before_action :set_record_page_for_show, only: :show

  def index
    @record_pages = Current.user.record_pages.order(record_date: :desc, created_at: :desc)
  end

  def show
    @owned = Current.user&.id == @record_page.user_id
  end

  def shared
    @record_page = RecordPage.find_signed(params[:signed_id], purpose: :shared_record_page)
    return head :not_found unless @record_page&.visibility == "link"

    @shared_page = true
    @owned = Current.user&.id == @record_page.user_id
    render :show
  rescue ActiveSupport::MessageVerifier::InvalidSignature
    head :not_found
  end

  def new
    record_date = requested_record_date
    return head :bad_request if record_date == :invalid

    @record_book = requested_record_book
    return head :not_found unless @record_book.is_a?(RecordBook)

    @record_page = @record_book.record_pages.new(
      user: Current.user,
      record_date: record_date || Date.current
    )
  end

  def create
    attributes = record_page_params
    @record_book = find_record_book(attributes.delete(:record_book_id))
    return head :not_found unless @record_book

    uploads = attributes.delete(:images)
    @record_page = @record_book.record_pages.new(user: Current.user)
    @record_page.assign_attributes(attributes)
    @record_page.images.attach(uploads) if uploads.present?

    if @record_page.save
      redirect_to @record_page, notice: "記録を保存しました。"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    attributes = record_page_params.except(:record_book_id)
    uploads = attributes.delete(:images)
    @record_page.assign_attributes(attributes)
    @record_page.images.attach(uploads) if uploads.present?

    if @record_page.save
      redirect_to @record_page, notice: "記録を更新しました。"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def confirm_destroy
  end

  def destroy
    @record_page.destroy!
    redirect_to record_pages_path, notice: "記録を削除しました。", status: :see_other
  end

  private
    def set_record_page
      @record_page = Current.user.record_pages.find(params[:id])
      @record_book = @record_page.record_book
    end

    def set_record_page_for_show
      @record_page = RecordPage.find(params[:id])
      return if @record_page.user_id == Current.user&.id || @record_page.visibility == "public"

      head :not_found
    end

    def record_page_params
      permitted = params.require(:record_page).permit(
        :record_date,
        :body,
        :record_book_id,
        :editor_data_json,
        :paper_style,
        :visibility,
        :tag_list,
        images: []
      )
      permitted = permitted.except(:images) unless Rails.env.development? || Rails.env.test?
      permitted
    end

    def requested_record_book
      find_record_book(params[:record_book_id])
    end

    def find_record_book(id)
      return Current.user.record_books.order(:created_at, :id).first if id.blank?
      return :invalid unless id.is_a?(String) && id.match?(/\A\d+\z/)

      Current.user.record_books.find_by(id: id)
    end

    def requested_record_date
      value = params[:record_date]
      return if value.blank?
      return :invalid unless value.is_a?(String) && value.match?(/\A\d{4}-\d{2}-\d{2}\z/)

      Date.iso8601(value)
    rescue Date::Error
      :invalid
    end
end
