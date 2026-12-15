# frozen_string_literal: true

require "rails_helper"
require "open3"

RSpec.describe Decidim::UserSessionDecorator do
  it "preserves department administrator permissions alongside session limiting" do
    participant = Decidim::User.new(roles: [])
    department_admin = Decidim::User.new(roles: ["department_admin"])

    expect(participant.department_admin?).to be(false)
    expect(department_admin.department_admin?).to be(true)
    expect(Decidim::User.devise_modules).to include(:session_limitable)
  end

  it "preserves both extensions after reloads" do
    script = <<~RUBY
      require_relative "config/application"
      Rails.application.config.before_initialize do
        Rails.application.config.enable_reloading = true
      end
      require_relative "config/environment"
      raise "Reloading is disabled" unless Rails.application.config.enable_reloading

      2.times do
        Rails.application.reloader.reload!
        raise "Session limiting was lost" unless Decidim::User.devise_modules.include?(:session_limitable)
        raise "Participant permissions were lost" unless Decidim::User.new(roles: []).department_admin? == false
        raise "Department admin permissions were lost" unless Decidim::User.new(roles: ["department_admin"]).department_admin? == true
      end
    RUBY

    output, status = Open3.capture2e(
      { "RAILS_ENV" => "test" },
      "bundle", "exec", "ruby", "-e", script
    )

    expect(status.success?).to be(true), output
  end

  it "enables only session limiting from Devise Security" do
    expect(Decidim::User.devise_modules).to include(:session_limitable)
    expect(Decidim::User.devise_modules & [:expirable, :password_archivable, :secure_validatable, :paranoid_verifiable]).to be_empty
  end

  it "reuses the unique_session_id column" do
    expect(Decidim::User.column_names).to include("unique_session_id")
  end
end
