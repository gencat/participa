# frozen_string_literal: true

require "rails_helper"

RSpec.describe Participa::SignInNotificationService do
  let(:organization) { create(:organization) }
  let(:user) { create(:user, :confirmed, organization:) }
  let(:signed_cookies) { {} }
  let(:cookie_jar) { double(signed: signed_cookies) }
  let(:request) do
    instance_double(
      ActionDispatch::Request,
      cookie_jar:,
      env: {},
      remote_ip: "203.0.113.10",
      ssl?: false,
      user_agent: "Mozilla/5.0 Chrome/120.0"
    )
  end

  it "schedules an unfamiliar-browser notification and renews recognition" do
    allow(SignInNotificationMailer).to receive_message_chain(:with, :new_sign_in).and_return(instance_double(ActionMailer::MessageDelivery, deliver_later: true))

    described_class.call(user:, request:)

    expect(signed_cookies.values).not_to be_empty
  end

  it "does not schedule again when the recognition cookie is valid" do
    signed_cookies["participa_browser_recognition_#{organization.id}_#{user.id}"] = {
      "version" => 1,
      "user_id" => user.id,
      "organization_id" => organization.id,
      "expires_at" => 30.days.from_now.to_i
    }

    expect(SignInNotificationMailer).not_to receive(:with)

    described_class.call(user:, request:)
  end

  it "does not treat recognition for another account as familiar" do
    signed_cookies["participa_browser_recognition_#{organization.id}_#{user.id}"] = {
      "version" => 1,
      "user_id" => user.id + 1,
      "organization_id" => organization.id,
      "expires_at" => 30.days.from_now.to_i
    }

    delivery = instance_double(ActionMailer::MessageDelivery, deliver_later: true)
    allow(SignInNotificationMailer).to receive_message_chain(:with, :new_sign_in).and_return(delivery)

    described_class.call(user:, request:)

    expect(delivery).to have_received(:deliver_later)
  end
end
