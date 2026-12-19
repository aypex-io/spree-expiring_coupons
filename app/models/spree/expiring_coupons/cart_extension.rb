# frozen_string_literal: true

module Spree
  module ExpiringCoupons
    ##
    # Takes an expired code off a cart the way Spree takes off one the cart has lost: the next read of the cart removes it
    # and warns the shopper, and checkout refuses to place the order at a price they haven't seen.
    #
    module CartExtension
      ##
      # Whether a code on this cart can no longer discount it.
      #
      # @return [TrueClass, FalseClass]
      #
      def coupon_code_unavailable? = super || expired_coupon_code.present?

      ##
      # Takes a code that can no longer discount this cart off it, and warns the shopper.
      #
      # Spree finds the code by what was entered last. That misses an expired one once the shopper has entered another, so
      # an expired code is found by the cart holding it.
      #
      # @return [Spree::Cart]
      #
      def remove_unavailable_coupon_code!
        return super unless expired_coupon_code

        removed = with_lock do
          # Asked again under the lock: a payment may have started meanwhile.
          if (coupon = expired_coupon_code)
            Spree::Promotions::DetachFromOwner.call(owner: self, promotion: coupon.promotion, clear_coupon_code: true)
          end
        end
        self.warnings |= [{code: "coupon_code_unavailable", message: I18n.t("spree.coupon_code_unavailable")}] if removed
        self
      end

      ##
      # The expired code this cart holds. None while a payment is open or taken: the gateway collects the total the
      # shopper approved, so the order has to be placed at that price.
      #
      # @param among [ActiveRecord::Relation<Spree::CouponCode>] the codes to look in
      # @return [Spree::CouponCode, NilClass]
      #
      def expired_coupon_code(among: Spree::CouponCode.all)
        coupon = among.held_by(self).expired.first
        coupon unless coupon.nil? || completion_claimed? || paying_with?(coupon)
      end

      private

      # Only a payment opened while the code still worked: a checkout may open a new one each time it loads. A gateway may
      # never say that a payment was abandoned, so even that one counts for a limited time after the code's end.
      def paying_with?(coupon)
        return false unless (coupon.expires_at + Spree::ExpiringCoupons.payment_window).future?

        payment_sessions.not_expired.where(status: "pending", created_at: ..coupon.expires_at).exists?
      end
    end
  end
end
