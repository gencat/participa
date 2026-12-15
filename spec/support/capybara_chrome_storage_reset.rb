# frozen_string_literal: true

require "capybara/selenium/driver"

# Capybara 3.40.0 resets Chrome sessions by sending the CDP command
# `Storage.clearDataForOrigin` with `origin: "*"`. Recent Chrome versions
# (seen with Chrome 158) reject it with "invalid argument: * is not a valid URL",
# so every system spec fails in its `after` hook. Because the error is raised
# before `Capybara::Session#reset!` waits for pending requests, in-flight AJAX
# requests then leak into the next spec and cause random errors.
#
# This patch replaces that single call with commands Chrome still accepts:
# it clears every cookie and the storage of the origin the session was on.
#
# Remove this file once a Capybara release no longer sends `origin: "*"`
# (see capybara/selenium/driver_specializations/chrome_driver.rb).
module Participa
  module CapybaraChromeStorageReset
    def reset!
      @participa_reset_origin = participa_current_origin if @browser
      super
    ensure
      @participa_reset_origin = nil
    end

    private

    def execute_cdp(cmd, params = {})
      return super unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

      super("Network.clearBrowserCookies")
      return if @participa_reset_origin.nil? || params[:storageTypes] == "cookies"

      super("Storage.clearDataForOrigin", origin: @participa_reset_origin, storageTypes: params[:storageTypes])
    end

    def participa_current_origin
      uri = URI.parse(@browser.current_url)
      return unless %w(http https).include?(uri.scheme)

      port = ":#{uri.port}" unless uri.port == uri.default_port
      "#{uri.scheme}://#{uri.host}#{port}"
    rescue StandardError
      nil
    end
  end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(Participa::CapybaraChromeStorageReset)
