# Spree::ExpiringCoupons

Spree can generate a batch of one-use coupon codes for a promotion, but they
all end when the promotion does. This gem issues codes **one at a time, each
with its own expiry**, for offers whose clock starts when the shopper gets
them: "30% off, this code works until Thursday at 3pm".

## Installation

Requires Spree 6.1 and Ruby >= 3.3.

```bash
bundle add spree-expiring_coupons
bin/rails generate spree:expiring_coupons:install
```

The generator adds one nullable column, `expires_at`, to `spree_coupon_codes`.
Codes you already have keep a blank expiry, which means they last as long as
their promotion, as before.

The store keeps working if your deploy serves the new code before the migration
has run. Restart any process that started before it, since Rails reads a table's
columns once: until then it can't issue codes, and treats none as expired.

## Usage

1. Create a coupon promotion with **multiple codes** and the discount you want.
   Spree asks for at least one code to start with. Those first codes have no
   expiry, so ask for 1 and don't hand it out.
2. Issue a code whenever you need one:

```ruby
coupon = promotion.issue_coupon_code!(expires_at: 72.hours.from_now)

coupon.display_code # => "BACK-7KQ2MX9PHT"
coupon.expires_at   # => the time to print in the email
```

The code starts with the promotion's `code_prefix`, if it has one. If the
promotion itself ends sooner, `expires_at` is the promotion's end, so it is
always the time the code really stops working.

Shoppers enter the code like any other, and Spree spends it when an order is
placed with it.

## What happens when a code expires

| Where the code is | What happens |
|---|---|
| Being entered | Refused: "The coupon code is expired" |
| On a cart | The next read of the cart takes the code off and warns with `coupon_code_unavailable`. Checkout won't place the order at the new price until the shopper has seen it |
| On a cart with a payment open | Stays, for up to 3 hours. The gateway collects the total the shopper approved, so it can't change while they are in a wallet window or a bank's check |
| On a cart that has been paid | Stays. The order is placed at the price that was paid |
| On a placed order, or a draft order made by staff | Stays |

A cart that also has another promotion falls back to that one's discount.

Change the 3 hours in an initializer:

```ruby
Spree::ExpiringCoupons.payment_window = 1.hour
```

A storefront that opens a payment as soon as the checkout loads keeps the code
for that long after the shopper's last visit to the checkout.

## API

Each code in the Admin API's `GET /api/v3/admin/promotions/:id/coupon_codes`
has an `expires_at`, which you can also filter by (`q[expires_at_lt]=…`). The
Store API is unchanged.

## How it hooks into Spree

It prepends four small modules, all in `app/models/spree/expiring_coupons`:

| Spree class | What changes |
|---|---|
| `Spree::CouponCode` | `expired?`, and the `expired` scope |
| `Spree::Promotion` | `issue_coupon_code!`; `eligible?` is false for a cart whose code has expired |
| `Spree::Cart` | `coupon_code_unavailable?` and `remove_unavailable_coupon_code!` include expired codes |
| `Spree::PromotionHandler::Coupon` | An expired code is refused before it is taken from a cart that is paying with it |

## Development

```bash
bundle install
bundle exec rake test_app
bundle exec rspec
bundle exec standardrb
```

`SPREE_VERSION=6.1.0 bundle update spree` tests the oldest Spree supported.

## Licence

The gem is available as open source under the terms of the [MIT
Licence](LICENSE).

## Code of Conduct

Everyone interacting in this project's codebases, issue trackers, and
communication channels is expected to follow the [code of
conduct](CODE_OF_CONDUCT.md).
