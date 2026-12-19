# Changelog

## 0.1.1

- Initial release, for Spree 6.1. (0.1.0 was tagged but never published.)
- `Spree::Promotion#issue_coupon_code!(expires_at:)` creates a one-use code
  with its own expiry.
- An expired code is refused when entered, and comes off a cart with a warning
  to the shopper, unless they are paying or have paid.
- The Admin API lists when each code expires.
