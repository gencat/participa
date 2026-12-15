# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Participant sign-in", type: :request do
  let(:organization) { create(:organization) }
  let(:password) { "a-strong-password-for-sign-in" }
  let(:participant) { create(:user, :confirmed, organization:, password:, password_confirmation: password) }
  let(:normal_browser) { new_browser }
  let(:private_browser) { new_browser }

  it "keeps only the latest session and alerts once per recognized browser" do
    expect { sign_in(normal_browser) }.to have_enqueued_mail(SignInNotificationMailer, :new_sign_in).once
    normal_browser.get "/account"
    expect(normal_browser.response).to have_http_status(:ok)

    expect { sign_in(private_browser) }.to have_enqueued_mail(SignInNotificationMailer, :new_sign_in).once
    expect_signed_out(normal_browser)
    normal_browser.delete "/users/sign_out"
    private_browser.get "/account"
    expect(private_browser.response).to have_http_status(:ok)

    expect { sign_in(normal_browser) }.not_to have_enqueued_mail(SignInNotificationMailer, :new_sign_in)
    expect_signed_out(private_browser)
    normal_browser.get "/account"
    expect(normal_browser.response).to have_http_status(:ok)

    expect { sign_in(private_browser) }.not_to have_enqueued_mail(SignInNotificationMailer, :new_sign_in)
    expect_signed_out(normal_browser)
    private_browser.get "/account"
    expect(private_browser.response).to have_http_status(:ok)
  end

  it "does not replace the current session or recognize the other browser after a failed sign-in" do
    sign_in(normal_browser)

    expect { sign_in(private_browser, password: "incorrect") }.not_to have_enqueued_mail(SignInNotificationMailer, :new_sign_in)
    expect_signed_out(private_browser)
    normal_browser.get "/account"
    expect(normal_browser.response).to have_http_status(:ok)

    expect { sign_in(private_browser) }.to have_enqueued_mail(SignInNotificationMailer, :new_sign_in).once
  end

  it "retains recognition after logout and renews it only on successful sign-in" do
    freeze_time do
      expect { sign_in(normal_browser) }.to have_enqueued_mail(SignInNotificationMailer, :new_sign_in).once
      cookie = recognition_cookie_header(normal_browser)
      expect(cookie).to match(/;\s*expires=#{90.days.from_now.httpdate}/i)
      expect(cookie).to match(/;\s*httponly\b/i)
      expect(cookie).to match(/;\s*secure\b/i)
      expect(cookie).to match(/;\s*samesite=lax\b/i)

      travel 1.minute
      expect { normal_browser.get "/account" }.not_to have_enqueued_mail(SignInNotificationMailer, :new_sign_in)
      expect(normal_browser.response).to have_http_status(:ok)
      expect(recognition_cookie_header(normal_browser)).to be_nil

      normal_browser.delete "/users/sign_out"
      expect(recognition_cookie_header(normal_browser)).to be_nil
      expect_signed_out(normal_browser)

      travel 89.days - 1.minute
      expect { sign_in(normal_browser) }.not_to have_enqueued_mail(SignInNotificationMailer, :new_sign_in)
      expires_at = 90.days.from_now
      expect(recognition_cookie_header(normal_browser)).to match(/;\s*expires=#{expires_at.httpdate}/i)
      normal_browser.delete "/users/sign_out"

      travel_to expires_at
      expect { sign_in(normal_browser) }.to have_enqueued_mail(SignInNotificationMailer, :new_sign_in).once
      normal_browser.get "/account"
      expect(normal_browser.response).to have_http_status(:ok)
    end
  end

  def new_browser
    open_session do |browser|
      browser.host! organization.host
      browser.https!
    end
  end

  def sign_in(browser, password: self.password)
    browser.post "/users/sign_in", params: { user: { email: participant.email, password: } }
  end

  def expect_signed_out(browser)
    browser.get "/account"
    expect(browser.response).to have_http_status(:redirect)
    expect(URI.parse(browser.response.location).path).to eq("/users/sign_in")
  end

  def recognition_cookie_header(browser)
    Array(browser.response.headers["Set-Cookie"]).flat_map(&:lines).find { |header| header.start_with?("participa_browser_recognition_") }
  end
end
