# frozen_string_literal: true

module Spree
  module ExpiringCoupons
    ##
    # Reads a coupon code's own expiry. A code without one lasts as long as its promotion.
    #
    module CouponCodeExtension
      extend ActiveSupport::Concern

      prepended do
        scope :expired, -> { where(expires_at: ..Time.current) }

        self.whitelisted_ransackable_attributes += %w[expires_at]
      end

      ##
      # Whether it is too late to enter this code.
      #
      # @return [TrueClass, FalseClass]
      #
      def expired? = expires_at.present? && !expires_at.future?
    end
  end
end
