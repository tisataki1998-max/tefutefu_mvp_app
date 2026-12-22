class RecordBooksController < ApplicationController
  def new
    @record_book = RecordBook.new
  end

  def create
    @record_book = Current.user.record_books.new(record_book_params)

    if @record_book.save
      redirect_to notebook_path(record_book_id: @record_book.id), notice: "記録帳を作成しました。"
    else
      render :new, status: :unprocessable_entity
    end
  end

  private
    def record_book_params
      params.require(:record_book).permit(:name)
    end
end
