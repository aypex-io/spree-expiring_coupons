# frozen_string_literal: true

module Spree
  module ExpiringCoupons
    ##
    # Refuses an expired code when it is entered, before Spree takes it from a cart that is paying with it.
    #
    module CouponHandlerExtension
      private

      # Spree calls this once the entered code is known to belong to a running promotion, and not to be a gift card.
      def handle_present_promotion
        coupon = promotion.coupon_codes.find_by(code: order.coupon_code.downcase)
        return super unless coupon&.expired?

        if promotion_exists_on_order?
          return super if promotion.eligible?(order)

          detach_promotion(promotion)
        end
        set_error_code(:coupon_code_expired)
      end
    end
  end
end
