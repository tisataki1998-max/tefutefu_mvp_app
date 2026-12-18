class TimelineController < ApplicationController
  include Paginatable

  def index
    @page = requested_page_number
    return head :bad_request unless @page

    @record_pages, @has_next_page, @has_previous_page = paginate_records(
      Current.user.record_pages
        .includes(:user)
        .order(record_date: :desc, created_at: :desc, id: :desc),
      @page
    )
  end
end
