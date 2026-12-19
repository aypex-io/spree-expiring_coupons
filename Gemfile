# frozen_string_literal: true

source "https://rubygems.org"

gemspec

# CI runs a matrix of Spree versions. SPREE_VERSION pins one (e.g. "6.1.0");
# left unset, Bundler resolves the newest release the gemspec allows.
gem "spree", ENV["SPREE_VERSION"] unless ENV["SPREE_VERSION"].to_s.empty?

gem "pg"
gem "propshaft"
gem "spree_dev_tools", "~> 1.0"

# Spree loads stringex, which requires ostruct without declaring it, and Ruby
# 4.0 no longer ships ostruct as a default gem.
gem "ostruct"

# A Railtie spree_dev_tools depends on but never requires; it has to be loaded
# before Rails initializes.
group :test do
  gem "rails-controller-testing"
end

group :development, :test do
  gem "standard", ">= 1.35.1", require: false
end
