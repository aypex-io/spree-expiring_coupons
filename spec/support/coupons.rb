# frozen_string_literal: true

module CouponHelpers
  # A 30% promotion whose codes are one-use, as a merchant sets one up.
  def batch_promotion(**attributes)
    create(:promotion, code: nil, multi_codes: true, number_of_codes: 1, **attributes).tap do |promotion|
      Spree::Promotion::Actions::CreateItemAdjustments.create!(
        promotion: promotion,
        calculator: Spree::Calculator::PercentOnLineItem.new(preferred_percent: 30)
      )
    end
  end

  # Enters the code the way the Store API does.
  def enter(code, cart)
    cart.coupon_code = code
    Spree.coupon_handler.new(cart, enable_gift_cards: false).apply.tap { cart.save! }
  end

  # The gateway has taken the cart's money; the order isn't placed yet.
  def take_payment(cart)
    session = create(:bogus_payment_session, :completed, cart: cart, amount: cart.total)
    create(:payment, cart: cart, order: nil, payment_method: session.payment_method,
      amount: cart.total, status: "completed", response_code: session.external_id)
    cart.reload
  end
end

RSpec.configure do |config|
  config.include CouponHelpers
  config.include ActiveSupport::Testing::TimeHelpers
end
