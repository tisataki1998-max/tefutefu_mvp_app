class ExploreController < ApplicationController
  include Paginatable

  MAX_QUERY_LENGTH = 100

  allow_unauthenticated_access

  def index
    @query = text_parameter(:q, MAX_QUERY_LENGTH)
    @tag = text_parameter(:tag, RecordPage::TAG_LENGTH_LIMIT)
    @page = requested_page_number
    return head :bad_request unless @query && @tag && @page

    records = RecordPage
      .where(visibility: "public")
      .includes(:user, images_attachments: :blob)

    if @query.present?
      escaped_query = ActiveRecord::Base.sanitize_sql_like(@query)
      records = records.where(
        "record_pages.body ILIKE :query OR :tag = ANY(record_pages.tags)",
        query: "%#{escaped_query}%",
        tag: @query
      )
    end
    records = records.where("? = ANY(record_pages.tags)", @tag) if @tag.present?

    @record_pages, @has_next_page, @has_previous_page = paginate_records(
      records.order(record_date: :desc, created_at: :desc, id: :desc),
      @page
    )
    @available_tags = RecordPage.where(visibility: "public")
      .select("DISTINCT unnest(tags) AS tag")
      .order(Arel.sql("tag"))
      .limit(20)
      .map(&:tag)
  end

  private
    def text_parameter(name, max_length)
      value = params[name]
      return "" if value.blank?
      return unless value.is_a?(String) && value.length <= max_length

      value.strip
    end
end
