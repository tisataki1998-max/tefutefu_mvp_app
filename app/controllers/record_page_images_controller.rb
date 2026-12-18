class RecordPageImagesController < ApplicationController
  allow_unauthenticated_access only: %i[ show shared ]
  before_action :resume_session

  def show
    record_page = RecordPage.find(params[:record_page_id])
    return head :not_found unless record_page.user_id == Current.user&.id || record_page.visibility == "public"

    serve_image(record_page)
  end

  def shared
    record_page = RecordPage.find_signed(params[:signed_id], purpose: :shared_record_page)
    return head :not_found unless record_page&.visibility == "link"

    serve_image(record_page)
  rescue ActiveSupport::MessageVerifier::InvalidSignature
    head :not_found
  end

  private
    def serve_image(record_page)
      attachment = record_page.images_attachments.find_by(id: params[:id])
      return head :not_found unless attachment

      response.headers["Cache-Control"] = "private, no-store" unless record_page.visibility == "public"
      send_data attachment.blob.download,
        type: attachment.blob.content_type,
        disposition: "inline",
        filename: attachment.blob.filename.sanitized
    end
end
