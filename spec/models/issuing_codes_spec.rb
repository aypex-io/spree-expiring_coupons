# frozen_string_literal: true

RSpec.describe Spree::Promotion, "#issue_coupon_code!" do
  let(:promotion) { batch_promotion(code_prefix: "BACK-") }

  it "creates one unused code on the promotion" do
    expect { promotion.issue_coupon_code!(expires_at: 3.days.from_now) }
      .to change { promotion.coupon_codes.unused.count }.by(1)
  end

  it "gives the code its own expiry" do
    freeze_time do
      expect(promotion.issue_coupon_code!(expires_at: 72.hours.from_now).expires_at).to eq(72.hours.from_now)
    end
  end

  it "starts the code with the promotion's prefix, in the case Spree stores codes in" do
    expect(promotion.issue_coupon_code!(expires_at: 1.day.from_now).code).to match(/\Aback-[a-z2-9]{10}\z/)
  end

  it "gives every shopper a different code" do
    codes = Array.new(5) { promotion.issue_coupon_code!(expires_at: 1.day.from_now).code }

    expect(codes.uniq.size).to eq(5)
  end

  it "never promises a code beyond the promotion's own end" do
    promotion.update!(expires_at: 1.day.from_now)
    promotion.reload # Linux keeps nanoseconds in memory; the database doesn't.

    expect(promotion.issue_coupon_code!(expires_at: 3.days.from_now).expires_at).to eq(promotion.expires_at)
  end

  it "refuses an expiry that has passed" do
    expect { promotion.issue_coupon_code!(expires_at: 1.minute.ago) }.to raise_error(ArgumentError, /future/)
  end

  it "refuses a promotion with one shared code" do
    shared = create(:promotion, code: "save20")

    expect { shared.issue_coupon_code!(expires_at: 1.day.from_now) }.to raise_error(ArgumentError, /multi_codes/)
  end
end
