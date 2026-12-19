# frozen_string_literal: true

module Spree
  module ExpiringCoupons
    ##
    # Reads a coupon code's own expiry. A code without one lasts as long as its promotion.
    #
    module CouponCodeExtension
      extend ActiveSupport::Concern

      prepended do
        scope :expired, -> { expiry_migrated? ? where(expires_at: ..Time.current) : none }

        self.whitelisted_ransackable_attributes += %w[expires_at]
      end

      class_methods do
        ##
        # Whether this process knows the gem's column. Many deploys serve new code before the migration has run. Until it
        # has, and the process has restarted, codes simply don't expire: the alternative is a store with no carts.
        #
        # @return [TrueClass, FalseClass]
        #
        def expiry_migrated? = column_names.include?("expires_at")
      end

      ##
      # Whether it is too late to enter this code.
      #
      # @return [TrueClass, FalseClass]
      #
      def expired? = self.class.expiry_migrated? && expires_at.present? && !expires_at.future?
    end
  end
end
