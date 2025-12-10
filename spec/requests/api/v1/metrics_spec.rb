require 'rails_helper'

RSpec.describe "API::V1::Metrics", type: :request do
  describe "GET /api/v1/keyword_density" do
    before do
      Review.create!(app_id: "com.test.app", date: "2025-01-01", content: "This game is addictive and fun", rating: 5)
      Review.create!(app_id: "com.test.app", date: "2025-01-02", content: "Not addictive at all", rating: 2)
      Review.create!(app_id: "com.test.app", date: "2025-02-01", content: "I love this", rating: 5)
    end

    it "returns density of term across date range" do
      get '/api/v1/keyword_density', params: {
        app_id: 'com.test.app',
        start_date: '2025-01-01',
        end_date: '2025-01-31',
        term: 'addictive'
      }
      expect(response).to have_http_status(:ok)
      body = JSON.parse(response.body)
      expect(body['total_reviews']).to eq(2)
      expect(body['matching_reviews']).to eq(2) # both Jan have 'addictive' substring
      expect(body['density_percent']).to be_within(0.0001).of(100.0)
    end
  end
end