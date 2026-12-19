# frozen_string_literal: true

class AddExpiresAtToSpreeCouponCodes < ActiveRecord::Migration[8.1]
  # Null means the code never expires by itself, which is every code that
  # exists before this runs. Guarded in case Spree adds the column too.
  def change
    add_column :spree_coupon_codes, :expires_at, :datetime, if_not_exists: true
  end
end
