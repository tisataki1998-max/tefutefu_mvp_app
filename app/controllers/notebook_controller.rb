class NotebookController < ApplicationController
  def show
    @record_books = Current.user.record_books.order(:created_at, :id)
    if params[:record_book_id].present?
      book_id = params[:record_book_id]
      return head :bad_request unless book_id.is_a?(String) && book_id.match?(/\A\d+\z/)

      @record_book = Current.user.record_books.find(book_id)
    else
      @record_book = @record_books.first
    end
    return head :not_found unless @record_book

    @years = current_record_pages
      .distinct
      .pluck(Arel.sql("EXTRACT(YEAR FROM record_date)::integer"))
      .sort
      .reverse

    @selected_date = requested_date
    return head :bad_request if @selected_date == :invalid

    if @selected_date
      return head :bad_request if params[:year].present? || params[:month].present?

      show_day
    else
      requested_year = integer_parameter(:year, 1..9999)
      return head :bad_request if params[:year].present? && requested_year.nil?

      @year = requested_year || @years.first || Date.current.year
      @month = integer_parameter(:month, 1..12)
      return head :bad_request if params[:month].present? && @month.nil?

      @month ? show_month : show_year
    end

    @year_links = (@years + [@year]).uniq.sort.reverse
  end

  private
    def current_record_pages
      @record_book.record_pages
    end

    def show_year
      @view = :year
      year_range = Date.new(@year, 1, 1)..Date.new(@year, 12, 31)
      record_counts_by_month = current_record_pages
        .where(record_date: year_range)
        .group(Arel.sql("EXTRACT(MONTH FROM record_date)::integer"))
        .count

      @months = (1..12).map do |month|
        { month: month, count: record_counts_by_month.fetch(month, 0) }
      end
      @navigation_month = @months.reverse.find { |month| month[:count].positive? }&.fetch(:month) ||
        (@year == Date.current.year ? Date.current.month : 1)
    end

    def show_month
      @view = :month
      @month_date = Date.new(@year, @month, 1)
      month_range = @month_date..@month_date.end_of_month
      calendar_start = @month_date - @month_date.wday
      calendar_end = month_range.end + (6 - month_range.end.wday)
      @record_counts_by_date = current_record_pages
        .where(record_date: calendar_start..calendar_end)
        .group(:record_date)
        .count

      @calendar_days = (calendar_start..calendar_end).to_a
      @navigation_month = @month
    end

    def show_day
      @view = :day
      @year = @selected_date.year
      @month = @selected_date.month
      @navigation_month = @month
      @record_pages = current_record_pages
        .where(record_date: @selected_date)
        .order(created_at: :desc, id: :desc)
        .to_a
    end

    def requested_date
      value = params[:date]
      return if value.blank?
      return :invalid unless value.is_a?(String) && value.match?(/\A\d{4}-\d{2}-\d{2}\z/)

      Date.iso8601(value)
    rescue Date::Error
      :invalid
    end

    def integer_parameter(name, range)
      value = params[name]
      return if value.blank? || !value.is_a?(String)

      integer = Integer(value, 10, exception: false)
      integer if integer && range.cover?(integer)
    end
end
