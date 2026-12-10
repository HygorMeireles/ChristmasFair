class Pagination
  PER_PAGE = 20

  attr_reader :current_page, :total_count

  def initialize(scope, page:, per_page: PER_PAGE)
    @scope = scope
    @per_page = per_page
    @total_count = scope.count
    @current_page = page.to_s.to_i.clamp(1, total_pages)
  end

  def records
    @scope.limit(@per_page).offset(offset)
  end

  def total_pages
    [ (total_count.to_f / @per_page).ceil, 1 ].max
  end

  def first_position
    [ offset + 1, total_count ].min
  end

  def last_position
    [ offset + @per_page, total_count ].min
  end

  def previous_page
    current_page - 1 if current_page > 1
  end

  def next_page
    current_page + 1 if current_page < total_pages
  end

  # Primeira, última e vizinhas da atual; nil marca um salto: [1, nil, 4, 5, 6, nil, 12]
  def pages
    visible = (1..total_pages).select { |page| page == 1 || page == total_pages || (page - current_page).abs <= 1 }
    visible.each_with_object([]) do |page, list|
      list << nil if list.any? && page - list.last > 1
      list << page
    end
  end

  private

  def offset
    (current_page - 1) * @per_page
  end
end
