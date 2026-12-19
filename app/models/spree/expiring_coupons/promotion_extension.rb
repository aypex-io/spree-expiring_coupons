# frozen_string_literal: true

module Spree
  module ExpiringCoupons
    ##
    # Issues codes with their own expiry from a promotion, and stops discounting a cart whose code has expired. Carts only:
    # a placed order, or one staff are drafting, keeps the discount it was given.
    #
    module PromotionExtension
      # No 0, 1, i, l or o: people type codes from an email on their phone.
      CODE_CHARACTERS = [*"a".."z", *"2".."9"] - %w[i l o]
      CODE_LENGTH = 10

      ##
      # Creates one coupon code that works once, until +expires_at+ or the promotion's own end if that is sooner.
      #
      # @example A code for one shopper, good for three days
      #   coupon = promotion.issue_coupon_code!(expires_at: 72.hours.from_now)
      #   coupon.display_code # => "BACK-7KQ2MX9PHT"
      #   coupon.expires_at
      #
      # @param expires_at [ActiveSupport::TimeWithZone, Time]
      # @return [Spree::CouponCode]
      # @raise [ArgumentError] when the promotion has one shared code, or the expiry has passed
      #
      def issue_coupon_code!(expires_at:)
        raise ArgumentError, "only a promotion with multi_codes can issue coupon codes" unless multi_codes?

        ends_at = [expires_at, self.expires_at].compact.min
        raise ArgumentError, "expires_at must be in the future" unless ends_at.future?

        random = SecureRandom.alphanumeric(CODE_LENGTH, chars: CODE_CHARACTERS)
        coupon_codes.create!(code: "#{code_prefix}#{random}".downcase, expires_at: ends_at)
      end

      ##
      # Whether the promotion discounts a cart or order. Asked on every recalculation.
      #
      # @param promotable [Spree::Cart, Spree::Order, Spree::LineItem]
      # @param options [Hash]
      # @return [TrueClass, FalseClass]
      #
      def eligible?(promotable, options = {})
        super && !(multi_codes? && promotable.is_a?(Spree::Cart) && promotable.expired_coupon_code(among: coupon_codes))
      end
    end
  end
end
