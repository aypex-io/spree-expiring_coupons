# frozen_string_literal: true

module Spree
  module ExpiringCoupons
    ##
    # Adds an expiry to Spree's coupon codes.
    #
    class Engine < ::Rails::Engine
      require "spree/core"
      isolate_namespace Spree
      engine_name "spree_expiring_coupons"

      config.generators do |g|
        g.test_framework :rspec
      end

      # to_prepare, not after_initialize: a code reload re-creates Spree's
      # classes without these modules. Prepending one twice does nothing.
      config.to_prepare do
        Spree::CouponCode.prepend(Spree::ExpiringCoupons::CouponCodeExtension)
        Spree::Promotion.prepend(Spree::ExpiringCoupons::PromotionExtension)
        Spree::Cart.prepend(Spree::ExpiringCoupons::CartExtension)
        Spree::PromotionHandler::Coupon.prepend(Spree::ExpiringCoupons::CouponHandlerExtension)
      end

      # Staff see when each of a promotion's codes expires.
      config.after_initialize do
        Spree.api.extension_fields.attribute(
          :admin_coupon_code_serializer, :expires_at, value: ->(coupon) { coupon.expires_at&.iso8601 if coupon.class.expiry_migrated? }
        )
      rescue Spree::Api::ExtensionFields::DuplicateField
        # A Spree that lists it already needs no help.
      end
    end
  end
end
