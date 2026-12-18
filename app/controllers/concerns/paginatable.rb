module Paginatable
  extend ActiveSupport::Concern

  PAGE_SIZE = 20
  MAX_PAGE_NUMBER = ((2**63) - 1) / PAGE_SIZE + 1

  private
    def requested_page_number
      return 1 if params[:page].blank?
      return unless params[:page].is_a?(String)

      page = Integer(params[:page], 10, exception: false)
      page if page&.positive? && page <= MAX_PAGE_NUMBER
    end

    def paginate_records(relation, page)
      records = relation
        .limit(PAGE_SIZE + 1)
        .offset((page - 1) * PAGE_SIZE)
        .to_a

      has_next_page = records.size > PAGE_SIZE
      records.pop if has_next_page
      [ records, has_next_page, page > 1 ]
    end
end
