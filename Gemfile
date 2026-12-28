# frozen_string_literal: true

source "https://rubygems.org"

ruby RUBY_VERSION
DECIDIM_VERSION = { git: "https://github.com/CodiTramuntana/decidim", branch: "backport/0.31/feat/unified_notification_on_proposes_loaded_massively" }.freeze

gem "decidim", DECIDIM_VERSION
gem "decidim-collaborative_texts", DECIDIM_VERSION
gem "decidim-demographics", DECIDIM_VERSION
gem "decidim-elections", DECIDIM_VERSION
gem "decidim-templates", DECIDIM_VERSION

gem "decidim-cdtb", "~> 0.5.6"
gem "decidim-challenges", "~> 0.9.0"
gem "decidim-department_admin", git: "https://github.com/gencat/decidim-module-department_admin", branch: "fixes/0.31"
gem "decidim-idcat_mobil", "~> 0.9.0"
gem "decidim-stratified_sortitions", "~> 0.1.1"
gem "decidim-term_customizer", git: "https://github.com/mainio/decidim-module-term_customizer.git", branch: "release/0.31-stable"
gem "decidim-verifications-members_picker", "~> 0.4.1"

# Internal modules
gem "decidim-home", path: "decidim-home"
gem "decidim-process-extended", path: "decidim-process-extended"
gem "decidim-recaptcha", path: "decidim-recaptcha"
gem "decidim-regulations", path: "decidim-regulations"
gem "decidim-top_comments", path: "decidim-top_comments"

gem "soda-ruby", require: false
gem "stringio", "~> 3.1.7"
gem "uri", "~> 1.1.1"

gem "puma"

gem "devise-security", "~> 0.18.0"
gem "dotenv", "~> 3.2.0"
gem "wkhtmltopdf-binary"

gem "daemons"
gem "deface"
gem "delayed_job_active_record"

gem "sitemap_generator", "~> 7.0"
gem "whenever", require: false

gem "hexapdf", "~> 1.1.0"
gem "recaptcha"

# Error uninitialized constant WickedPdf::WickedPdfHelper::Assets::SprocketsEnvironment::Sprockets
# in update to 2.8.0
# https://github.com/mileszs/wicked_pdf/issues/1102
gem "wicked_pdf", "~> 2.8.2"

group :development, :test do
  gem "bootsnap"
  gem "byebug", platform: :mri
  gem "decidim-dev", DECIDIM_VERSION
  gem "faker"
  gem "rspec-rails"
  gem "rubocop-factory_bot", require: false
  gem "rubocop-faker"
  gem "rubocop-rspec", require: false
  gem "rubocop-rspec_rails", require: false
end

group :development do
  gem "letter_opener_web", "~> 3.0"
  gem "listen"
  gem "web-console"
end

group :test do
  gem "capybara-screenshot"
  gem "database_cleaner"
end
