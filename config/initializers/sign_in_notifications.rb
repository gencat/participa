# frozen_string_literal: true

Warden::Manager.after_set_user do |user, warden, options|
  next unless options[:scope].to_s == "user"
  next unless options[:event].to_s == "authentication"
  next unless user.is_a?(Decidim::User)
  next unless user.persisted?

  marker = "participa.sign_in_notification_processed.#{user.id}"
  next if warden.request.env[marker]

  Participa::SignInNotificationService.call(user:, request: warden.request)
end
