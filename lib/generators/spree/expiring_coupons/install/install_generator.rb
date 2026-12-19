# frozen_string_literal: true

module Spree
  module ExpiringCoupons
    module Generators
      ##
      # Copies the gem's migration into the host application.
      #
      class InstallGenerator < Rails::Generators::Base
        desc "Copies the spree-expiring_coupons migration, and runs it if you say so."

        class_option :auto_run_migrations, type: :boolean, default: false,
          desc: "Run the migration without asking"

        # Scoped to this gem, so other gems' pending migrations stay put.
        def copy_migrations
          rake "spree_expiring_coupons:install:migrations"
        end

        def run_migrations
          if options[:auto_run_migrations] || yes?("Run the migration now? [y/N]")
            rake "db:migrate"
          else
            say_status :skip, "db:migrate: run it before issuing codes", :yellow
          end
        end
      end
    end
  end
end
