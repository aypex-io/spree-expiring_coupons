# frozen_string_literal: true

require "spree/api/testing_support/v3/base"

RSpec.describe "Codes that expire, through the API", type: :request do
  let(:promotion) { batch_promotion }
  let(:coupon) { promotion.issue_coupon_code!(expires_at: 72.hours.from_now) }
  let(:cart) { create(:cart_with_line_items, line_items_price: 100) }
  let(:gone) { coupon.expires_at + 1.second }
  let(:json) { JSON.parse(response.body) }
  let(:base) { "/api/v3/store/carts/#{cart.prefixed_id}" }
  let(:headers) do
    {"x-spree-api-key" => create(:api_key, :publishable, store: cart.store).token, "x-spree-token" => cart.token}
  end

  def enter_code
    post "#{base}/discount_codes", params: {code: coupon.code}, headers: headers, as: :json
  end

  it "applies a code" do
    enter_code

    expect(json["total"]).to eq("70.00")
  end

  it "says why an expired code is refused" do
    coupon
    travel_to(gone) { enter_code }

    expect(response.body).to include(I18n.t("spree.coupon_code_expired"))
  end

  describe "a cart read after its code has gone" do
    before do
      enter_code
      travel_to(gone) { get base, headers: headers, as: :json }
    end

    it "warns the shopper" do
      expect(json["warnings"].map { |warning| warning["code"] }).to eq(["coupon_code_unavailable"])
    end

    it "shows the full price" do
      expect(json["total"]).to eq("100.00")
    end
  end

  describe "for staff" do
    include_context "API v3 Admin authenticated"

    def listed_codes(**query)
      get "/api/v3/admin/promotions/#{promotion.prefixed_id}/coupon_codes", params: query, headers: bearer_headers
      JSON.parse(response.body)["data"]
    end

    let(:store) { Spree::Store.default }

    it "lists when a code expires" do
      coupon

      expect(listed_codes.find { |row| row["code"] == coupon.code }["expires_at"]).to eq(coupon.reload.expires_at.iso8601)
    end

    it "lists no expiry for one without" do
      expect(listed_codes.first.fetch("expires_at")).to be_nil
    end

    it "filters by it" do
      coupon

      expect(listed_codes(q: {expires_at_not_null: true}).map { |row| row["code"] }).to eq([coupon.code])
    end
  end
end
