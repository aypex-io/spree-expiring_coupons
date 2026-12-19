# frozen_string_literal: true

# A shopper in a wallet window or a bank's check when the code runs out: the
# gateway collects the total they approved, whatever the cart says by then.
RSpec.describe "Paying while a code runs out", type: :request do
  let(:coupon) { batch_promotion.issue_coupon_code!(expires_at: 72.hours.from_now) }
  let(:cart) { create(:cart_ready_for_delivery, line_items_price: 100, shipping_cost: 0) }
  let(:gateway) { create(:bogus_payment_method, store: cart.store) }
  let(:base) { "/api/v3/store/carts/#{cart.prefixed_id}" }
  let(:headers) do
    {"x-spree-api-key" => create(:api_key, :publishable, store: cart.store).token, "x-spree-token" => cart.token}
  end

  before do
    enter(coupon.code, cart)
    travel_to(coupon.expires_at - 1.minute) { open_payment }
  end

  def open_payment
    post "#{base}/payment_sessions", params: {payment_method_id: gateway.prefixed_id}, headers: headers, as: :json
  end

  def read_cart
    get base, headers: headers, as: :json
    JSON.parse(response.body)
  end

  it "keeps the price on the cart while the payment is open" do
    travel_to(coupon.expires_at + 10.minutes) { expect(read_cart["total"]).to eq("70.00") }
  end

  it "places the order at the price the shopper approved" do
    travel_to(coupon.expires_at + 10.minutes) do
      read_cart
      patch "#{base}/payment_sessions/#{cart.payment_sessions.first.prefixed_id}/complete", headers: headers, as: :json
      cart.payment_sessions.reload.first.find_or_create_payment!.update_columns(status: "completed")
      post "#{base}/complete", headers: headers, as: :json
    end

    expect(Spree::Order.complete.pluck(:total, :cart_id)).to eq([[70, cart.id]])
  end

  it "lets the code go once the payment has been left open too long" do
    travel_to(coupon.expires_at + Spree::ExpiringCoupons.payment_window + 1.second) do
      expect(read_cart["total"]).to eq("100.00")
    end
  end

  # A checkout may open a new payment each time it loads.
  it "doesn't let a newer payment keep the code any longer" do
    travel_to(coupon.expires_at + 2.hours) { open_payment }

    travel_to(coupon.expires_at + 4.hours) { expect(read_cart["total"]).to eq("100.00") }
  end

  it "doesn't let a payment opened after the code ended keep it at all" do
    cart.payment_sessions.first.cancel

    travel_to(coupon.expires_at + 10.minutes) do
      open_payment
      expect(read_cart["total"]).to eq("100.00")
    end
  end

  it "doesn't let a payment touched after the code ended keep it any longer" do
    travel_to(coupon.expires_at + 2.hours) { cart.payment_sessions.first.touch }

    travel_to(coupon.expires_at + 4.hours) { expect(read_cart["total"]).to eq("100.00") }
  end

  it "lets the code go when the payment is canceled" do
    cart.payment_sessions.first.cancel

    travel_to(coupon.expires_at + 10.minutes) { expect(read_cart["total"]).to eq("100.00") }
  end
end
