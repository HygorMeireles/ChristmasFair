require "test_helper"

class Financial::ProfitDistributionTest < ActiveSupport::TestCase
  test "splits seventy percent equally and thirty percent among preparation leads" do
    distribution = Financial::ProfitDistribution.new(profit_cents: 10_000)

    assert_equal 7_000, distribution.base_pool_cents
    assert_equal 3_000, distribution.preparation_pool_cents
    assert_equal 10_000, distribution.entries.sum(&:profit_share_cents)
    assert_equal [ 2_000, 2_000, 2_000, 1_000, 1_000, 1_000, 1_000 ], distribution.entries.map(&:profit_share_cents)
  end

  test "does not distribute a negative balance" do
    distribution = Financial::ProfitDistribution.new(profit_cents: -500)

    assert_equal 0, distribution.profit_cents
    assert_equal [ 0, 0, 0, 0, 0, 0, 0 ], distribution.entries.map(&:profit_share_cents)
  end

  test "adds each purchaser reimbursement to the amount they receive" do
    distribution = Financial::ProfitDistribution.new(
      profit_cents: 10_000,
      reimbursements_by_member: { brownie_lead_name: 10_809 }
    )

    brownie_lead = distribution.entries.first
    assert_equal 2_000, brownie_lead.profit_share_cents
    assert_equal 10_809, brownie_lead.reimbursement_cents
    assert_equal 12_809, brownie_lead.total_cents
  end
end
