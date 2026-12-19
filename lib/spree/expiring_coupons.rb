# frozen_string_literal: true

require "spree_core"
require "spree/expiring_coupons/version"
require "spree/expiring_coupons/engine"

module Spree
  module ExpiringCoupons
    ##
    # How long a payment left open keeps an expired code on its cart. Long enough for a wallet window or a bank's check,
    # and short enough that a payment nobody finished doesn't keep the code for good.
    #
    # @return [ActiveSupport::Duration]
    #
    mattr_accessor :payment_window, default: 3.hours
  end
end
