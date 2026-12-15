# frozen_string_literal: true

class SignInNotificationMailer < ApplicationMailer
  layout "decidim/mailer"

  def new_sign_in
    @user = params[:participant]
    @organization = params[:organization]
    @authenticated_at = params[:authenticated_at]
    @browser = params[:browser]
    @ip = params[:ip]

    locale = @user.locale.presence&.to_sym
    locale = @organization.default_locale.to_sym if locale.blank?
    locale = I18n.locale unless I18n.available_locales.include?(locale)

    I18n.with_locale(locale) do
      mail(to: @user.email, subject: I18n.t("sign_in_notification.subject"))
    end
  end
end
