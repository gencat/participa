# frozen_string_literal: true

module Decidim::UserSessionDecorator
  def self.decorate
    Decidim::User.class_eval do
      devise :session_limitable
    end
  end
end

Decidim::UserSessionDecorator.decorate
