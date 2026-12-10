require "test_helper"

class PaginationTest < ActiveSupport::TestCase
  test "shows the neighbours of the current page and marks the gaps" do
    assert_equal [ 1, 2, nil, 12 ], pages(current: 1)
    assert_equal [ 1, nil, 5, 6, 7, nil, 12 ], pages(current: 6)
    assert_equal [ 1, nil, 11, 12 ], pages(current: 12)
  end

  test "an empty list still has one page" do
    pagination = Pagination.new(Order.none, page: 4)

    assert_equal 1, pagination.current_page
    assert_equal 0, pagination.first_position
    assert_nil pagination.next_page
  end

  private

  def pages(current:)
    scope = Object.new
    def scope.count = 240
    Pagination.new(scope, page: current).pages
  end
end
