# frozen_string_literal: true

RSpec.describe Spree::Cart, "holding a code that expires" do
  let(:coupon) { batch_promotion.issue_coupon_code!(expires_at: 72.hours.from_now) }
  let(:cart) { create(:cart_with_line_items, line_items_price: 100) }

  before { enter(coupon.code, cart) }

  def total_after_recalculating(at:)
    travel_to(at) { described_class.find(cart.id).tap(&:recalculate_totals!).total }
  end

  # What the Store API does on every read of the cart.
  def come_back(at: coupon.expires_at + 1.second)
    travel_to(at) { described_class.find(cart.id).remove_unavailable_coupon_code! }
  end

  it "keeps the discount until the code expires" do
    expect(total_after_recalculating(at: coupon.expires_at - 1.second)).to eq(70)
  end

  it "loses the discount when it does" do
    expect(total_after_recalculating(at: coupon.expires_at + 1.second)).to eq(100)
  end

  it "reports nothing while the code lasts" do
    expect(cart.reload.coupon_code_unavailable?).to be(false)
  end

  describe "when the shopper comes back after the code has gone" do
    it "tells them" do
      expect(come_back.warnings.map { |warning| warning[:code] }).to eq(["coupon_code_unavailable"])
    end

    it "shows the full price" do
      expect(come_back.reload.total).to eq(100)
    end

    it "clears the code they had entered" do
      expect(come_back.reload.coupon_code).to be_nil
    end

    it "tells them only once" do
      come_back

      expect(come_back(at: coupon.expires_at + 1.hour).warnings).to be_empty
    end
  end

  # Spree forgets the entered code when the next one fails, but the first one
  # goes on discounting the cart.
  describe "when they have since tried a code that failed" do
    before { cart.update_column(:coupon_code, nil) }

    it "still tells them" do
      expect(come_back.warnings.map { |warning| warning[:code] }).to eq(["coupon_code_unavailable"])
    end

    it "still shows the full price" do
      expect(come_back.reload.total).to eq(100)
    end

    it "tells them only once" do
      come_back

      expect(come_back(at: coupon.expires_at + 1.hour).warnings).to be_empty
    end
  end

  # The bigger discount wins while both are there.
  describe "beside a shared code" do
    let(:shared) { create(:promotion_with_item_adjustment, code: "twenty", adjustment_rate: 20) }

    before do
      cart.reload
      enter(shared.code, cart)
    end

    it "gives the bigger of the two while it lasts" do
      expect(cart.reload.total).to eq(70)
    end

    it "falls back to the shared code's discount" do
      expect(come_back.reload.total).to eq(80)
    end
  end

  it "keeps the price a payment was taken at, however late the order is placed" do
    take_payment(cart)

    expect(total_after_recalculating(at: coupon.expires_at + 1.week)).to eq(70)
  end

  it "doesn't take the code off a cart that has paid" do
    take_payment(cart)

    expect(come_back(at: coupon.expires_at + 1.week).reload.total).to eq(70)
  end
end
