# frozen_string_literal: true

RSpec.describe Spree::PromotionHandler::Coupon, "with codes that expire" do
  let(:promotion) { batch_promotion }
  let(:coupon) { promotion.issue_coupon_code!(expires_at: 72.hours.from_now) }
  let(:cart) { create(:cart_with_line_items, line_items_price: 100) }

  it "takes the discount off while the code lasts" do
    enter(coupon.code, cart)

    expect(cart.reload.total).to eq(70)
  end

  it "refuses the code once it has expired" do
    coupon
    travel_to(coupon.expires_at + 1.second) do
      expect(enter(coupon.code, cart).status_code).to eq(:coupon_code_expired)
    end
  end

  it "refuses the code at the very moment it expires" do
    coupon
    travel_to(coupon.reload.expires_at, with_usec: true) do
      expect(enter(coupon.code, cart).status_code).to eq(:coupon_code_expired)
    end
  end

  it "leaves the price alone when it refuses" do
    coupon
    travel_to(coupon.expires_at + 1.second) { enter(coupon.code, cart) }

    expect(cart.reload.total).to eq(100)
  end

  it "doesn't take an expired code from a cart that is paying with it" do
    enter(coupon.code, cart)
    take_payment(cart)

    travel_to(coupon.expires_at + 1.minute) { enter(coupon.code, create(:cart_with_line_items)) }

    expect(coupon.reload.cart).to eq(cart)
  end

  describe "entered again on the cart that has it" do
    before { enter(coupon.code, cart) }

    it "answers as Spree does while the code lasts" do
      expect(enter(coupon.code, cart).status_code).to eq(:coupon_code_already_applied)
    end

    it "is refused once expired" do
      travel_to(coupon.expires_at + 1.second) do
        expect(enter(coupon.code, cart).status_code).to eq(:coupon_code_expired)
      end
    end

    it "takes the discount off as it refuses" do
      travel_to(coupon.expires_at + 1.second) { enter(coupon.code, cart) }

      expect(cart.reload.total).to eq(100)
    end
  end

  it "leaves Spree's own batch codes without an expiry" do
    travel_to(10.years.from_now) do
      enter(promotion.coupon_codes.first.code, cart)
    end

    expect(cart.reload.total).to eq(70)
  end

  it "leaves a promotion's shared code alone" do
    shared = create(:promotion_with_item_adjustment, code: "ten", adjustment_rate: 10)
    enter(shared.code, cart)

    expect(cart.reload.total).to eq(90)
  end
end
