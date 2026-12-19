# frozen_string_literal: true

RSpec.describe "Placing an order with a code that expires" do
  let(:coupon) { batch_promotion.issue_coupon_code!(expires_at: 72.hours.from_now) }
  let(:cart) { create(:cart_ready_for_delivery, line_items_price: 100, shipping_cost: 0) }
  let(:gone) { coupon.expires_at + 1.second }

  before do
    enter(coupon.code, cart)
    cart.reload
  end

  def pay_by_check(cart)
    create(:payment, cart: cart, order: nil, payment_method: Spree::PaymentMethod.first, amount: cart.total)
  end

  def place(cart)
    Spree.carts_complete_workflow.call(cart: Spree::Cart.find(cart.id))
  end

  # A refused checkout answers with the cart, whose total could pass for the order's.
  def placed_total(cart)
    result = place(cart)
    result.value.total if result.value.is_a?(Spree::Order)
  end

  it "charges the discounted price" do
    pay_by_check(cart)

    expect(placed_total(cart)).to eq(70)
  end

  it "uses the code up" do
    pay_by_check(cart)
    place(cart)

    expect(coupon.reload).to be_used
  end

  it "won't let a second cart use it" do
    pay_by_check(cart)
    place(cart)

    expect(enter(coupon.code, create(:cart_with_line_items)).status_code).to eq(:coupon_code_used)
  end

  # The shopper saw 70; placing it at 100 would charge a price they never agreed to.
  it "refuses to place an unpaid cart whose code has gone" do
    pay_by_check(cart)

    travel_to(gone) { expect(place(cart).error.to_s).to include(I18n.t("spree.coupon_code_unavailable")) }
  end

  it "places no order for it" do
    pay_by_check(cart)

    travel_to(gone) { expect { place(cart) }.not_to change(Spree::Order, :count) }
  end

  describe "when the money was taken before the code went" do
    before { take_payment(cart) }

    it "places the order" do
      travel_to(gone) { expect(place(cart)).to be_success }
    end

    it "keeps the price that was paid" do
      travel_to(gone) { expect(placed_total(cart)).to eq(70) }
    end

    it "uses the code up" do
      travel_to(gone) { place(cart) }

      expect(coupon.reload).to be_used
    end
  end

  it "keeps the discount when a placed order is recalculated later" do
    pay_by_check(cart)
    order = place(cart).value

    travel_to(gone + 1.month) { order.reload.recalculate_totals! }

    expect(order.reload.total).to eq(70)
  end

  it "leaves a staff draft order holding the code at its price" do
    draft = create(:order_with_line_items, line_items_price: 100, shipment_cost: 0)
    other = batch_promotion.issue_coupon_code!(expires_at: 72.hours.from_now)
    enter(other.code, draft)

    travel_to(gone) { draft.reload.recalculate_totals! }

    expect(draft.reload.item_total + draft.discount_total).to eq(70)
  end
end
