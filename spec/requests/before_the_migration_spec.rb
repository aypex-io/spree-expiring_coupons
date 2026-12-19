# frozen_string_literal: true

# Many deploys serve new code before the migration has run, and a process that
# started in that gap goes on without the column until it is restarted.
RSpec.describe "Before the migration has reached a process", type: :request do
  let(:promotion) { batch_promotion }
  let(:cart) { create(:cart_with_line_items, line_items_price: 100) }
  let(:headers) do
    {"x-spree-api-key" => create(:api_key, :publishable, store: cart.store).token, "x-spree-token" => cart.token}
  end
  let(:connection) { ActiveRecord::Base.connection }

  def drop_column = connection.remove_column(:spree_coupon_codes, :expires_at)

  def restore_column = connection.add_column(:spree_coupon_codes, :expires_at, :datetime)

  before do
    drop_column
    Spree::CouponCode.reset_column_information
    Spree::CouponCode.new # Rails reads a table's columns once per process.
  end

  after do
    restore_column unless connection.column_exists?(:spree_coupon_codes, :expires_at)
    Spree::CouponCode.reset_column_information
  end

  shared_examples "a working store" do
    it "serves the cart" do
      get "/api/v3/store/carts/#{cart.prefixed_id}", headers: headers, as: :json

      expect(response).to have_http_status(:ok)
    end

    it "accepts Spree's own batch codes" do
      post "/api/v3/store/carts/#{cart.prefixed_id}/discount_codes",
        params: {code: promotion.coupon_codes.first.code}, headers: headers, as: :json

      expect(cart.reload.total).to eq(70)
    end

    it "lists codes in the Admin API without an expiry" do
      code = Spree.api.admin_coupon_code_serializer.new(promotion.coupon_codes.first, params: {store: cart.store}).to_h

      expect(code.stringify_keys["expires_at"]).to be_nil
    end
  end

  context "when the column isn't there yet" do
    it_behaves_like "a working store"
  end

  context "when the process started without it" do
    before { restore_column }

    it_behaves_like "a working store"
  end
end
