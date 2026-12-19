# frozen_string_literal: true

lib = File.expand_path("lib", __dir__)
$LOAD_PATH.unshift lib unless $LOAD_PATH.include?(lib)

require "spree/expiring_coupons/version"

Gem::Specification.new do |s|
  s.platform = Gem::Platform::RUBY
  s.name = "spree-expiring_coupons"
  s.version = Spree::ExpiringCoupons::VERSION
  s.summary = "One-use Spree coupon codes that each expire at their own time"
  s.description = "Issues single coupon codes from a Spree promotion, each with its own expiry, " \
                  "for win-back emails, apologies and other offers that start counting when the " \
                  "shopper receives them."
  s.required_ruby_version = ">= 3.3"

  s.author = "Aypex"
  s.email = "hello@aypex.io"
  s.homepage = "https://github.com/aypex-io/spree-expiring_coupons"
  s.license = "MIT"

  s.metadata = {
    "source_code_uri" => s.homepage,
    "bug_tracker_uri" => "#{s.homepage}/issues",
    "changelog_uri" => "#{s.homepage}/blob/main/CHANGELOG.md",
    "rubygems_mfa_required" => "true"
  }

  s.files = Dir["{app,config,db,lib}/**/*", "LICENSE", "CODE_OF_CONDUCT.md", "Rakefile", "README.md", "CHANGELOG.md"]
  s.require_path = "lib"

  # 6.1 and later 6.x: the extension points it relies on are Spree 6.1's.
  s.add_dependency "spree", "~> 6.1"
end
