# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Open data", type: :request do
  let!(:organization) { create(:organization, available_locales: %w(ca es en oc)) }

  before do
    host! organization.host
  end

  %w(ca es en oc).each do |locale|
    it "renders help for the exported authors names in #{locale}" do
      get "/open-data", params: { locale: }

      expect(response).to have_http_status(:ok)
      document = Nokogiri::HTML(response.body)

      expect(document.at_css("html")["lang"]).to eq(locale)
      expect(document.css("#panel-title--detailed li").map(&:text)).to include(
        " authors_names: #{I18n.t("decidim.open_data.help.proposals.authors_names", locale:, raise: true)} "
      )
      expect(response.body).not_to include("Translation missing")
    end
  end
end
