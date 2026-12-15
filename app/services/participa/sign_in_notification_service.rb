# frozen_string_literal: true

module Participa
  # Handles browser recognition and unfamiliar-browser alerts after participant
  # authentication. Recognition is account-scoped evidence only; it does not
  # authenticate a user or identify a physical device.
  #
  # A signed recognition cookie is renewed for 90 days after successful
  # authentication. An unfamiliar browser is marked as recognized only after
  # its notification has been queued successfully. Processing is deduplicated
  # within the current request environment, not across separate sign-in flows.
  class SignInNotificationService
    COOKIE_VERSION = 1
    RECOGNITION_LIFETIME = 90.days

    class << self
      # @param user [Decidim::User] The participant who authenticated.
      # @param request [ActionDispatch::Request] The request carrying cookies
      #   and client authentication context.
      def call(user:, request:)
        new(user:, request:).call
      end
    end

    def initialize(user:, request:)
      @user = user
      @request = request
    end

    def call
      return unless notification_eligible?

      if recognized?
        renew_recognition_cookie
        mark_processed
        return
      end

      mail = SignInNotificationMailer.with(
        participant: @user,
        organization: @user.organization,
        authenticated_at: Time.current,
        browser: browser_description,
        ip: @request.remote_ip
      ).new_sign_in

      mail.deliver_later
      renew_recognition_cookie
      mark_processed
    end

    private

    def notification_eligible?
      @user.is_a?(Decidim::User) &&
        @user.persisted? &&
        @user.organization.present?
    end

    def mark_processed
      @request.env[processed_marker] = true
    end

    def processed_marker
      "participa.sign_in_notification_processed.#{@user.id}"
    end

    def processed?
      @request.env[processed_marker]
    end

    def recognized?
      return false if processed?

      payload = @request.cookie_jar.signed[cookie_name]
      valid_payload?(payload)
    rescue ActionDispatch::Cookies::CookieOverflow,
           ActiveSupport::MessageVerifier::InvalidSignature,
           ActiveSupport::MessageEncryptor::InvalidMessage,
           NoMethodError
      false
    end

    def valid_payload?(payload)
      return false unless payload.is_a?(Hash)

      payload["version"] == COOKIE_VERSION &&
        payload["user_id"] == @user.id &&
        payload["organization_id"] == @user.organization.id &&
        payload["expires_at"].to_i > Time.current.to_i
    rescue NoMethodError
      false
    end

    def renew_recognition_cookie
      expires_at = RECOGNITION_LIFETIME.from_now
      payload = {
        "version" => COOKIE_VERSION,
        "user_id" => @user.id,
        "organization_id" => @user.organization.id,
        "expires_at" => expires_at.to_i
      }

      @request.cookie_jar.signed[cookie_name] = {
        value: payload,
        expires: expires_at,
        httponly: true,
        secure: @request.ssl?,
        same_site: :lax,
        path: "/"
      }
    end

    def cookie_name
      "participa_browser_recognition_#{@user.organization.id}_#{@user.id}"
    end

    def browser_description
      browser = Browser.new(@request.user_agent)
      parts = [browser.name, browser.platform&.name].compact.compact_blank.uniq
      parts.join(" / ").presence || I18n.t("sign_in_notification.unknown_browser")
    rescue StandardError
      I18n.t("sign_in_notification.unknown_browser")
    end
  end
end
