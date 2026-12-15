# frozen_string_literal: true

require "rails_helper"

RSpec.describe SignInNotificationMailer do
  let(:organization) { create(:organization) }
  let(:user) { create(:user, :confirmed, organization:, locale: "ca") }

  it "renders localized sign-in details and escapes browser data" do
    mail = described_class.with(
      participant: user,
      organization:,
      authenticated_at: Time.zone.parse("2026-12-14 16:00"),
      browser: "<script>alert(1)</script>",
      ip: "203.0.113.10"
    ).new_sign_in

    expect(mail.to).to eq([user.email])
    expect(mail.subject).to eq(I18n.t("sign_in_notification.subject", locale: :ca))
    expect(mail.html_part.body.decoded).to include("&lt;script&gt;")
    expect(mail.text_part.body.decoded).to include("203.0.113.10")
  end
end
