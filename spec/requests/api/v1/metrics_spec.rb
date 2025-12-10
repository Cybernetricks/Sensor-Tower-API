require 'rails_helper'

RSpec.describe "API::V1::Metrics", type: :request do
  describe "GET /api/v1/keyword_density" do
    before do
      Review.create!(app_id: "com.test.app", date: "2025-01-01", country: "US", content: "This game is addictive and fun", rating: 5)
      Review.create!(app_id: "com.test.app", date: "2025-01-02", country: "UK", content: "Not addictive at all", rating: 2)
      Review.create!(app_id: "com.test.app", date: "2025-02-01", country: "US", content: "I love this", rating: 5)
      Review.create!(app_id: "com.test.app", date: "2025-02-15", country: "UK", content: "A lovely game with appealing themery", rating: 4)
    end

    context "returns density of term" do
      it "across date range" do
        get '/api/v1/keyword_density', params: {
          app_id: 'com.test.app',
          start_date: '2025-01-01',
          end_date: '2025-01-31',
          term: 'addictive'
        }
        expect(response).to have_http_status(:ok)
        body = JSON.parse(response.body)
        expect(body['total_reviews']).to eq(2)
        expect(body['matching_reviews']).to eq(2)
        expect(body['density_percent']).to be_within(0.0001).of(100.0)
      end

      it "outside date range" do
        get '/api/v1/keyword_density', params: {
          app_id: 'com.test.app',
          start_date: '2024-01-01',
          end_date: '2024-12-31',
          term: 'addictive'
        }
        expect(response).to have_http_status(:ok)
        body = JSON.parse(response.body)
        expect(body['total_reviews']).to eq(0)
        expect(body['matching_reviews']).to eq(0)
        expect(body['density_percent']).to be_within(0.0001).of(0.0)
      end

      it "across date range of same date" do
        get '/api/v1/keyword_density', params: {
          app_id: 'com.test.app',
          start_date: '2025-01-01',
          end_date: '2025-01-01',
          term: 'addictive'
        }
        expect(response).to have_http_status(:ok)
        body = JSON.parse(response.body)
        expect(body['total_reviews']).to eq(1)
        expect(body['matching_reviews']).to eq(1)
        expect(body['density_percent']).to be_within(0.0001).of(100.0)
      end

      it "across no date range" do
        get '/api/v1/keyword_density', params: {
          app_id: 'com.test.app',
          term: 'addictive'
        }
        expect(response).to have_http_status(:bad_request)
      end

      it "after date" do
        get '/api/v1/keyword_density', params: {
          app_id: 'com.test.app',
          start_date: '2025-01-20',
          term: 'love'
        }
        expect(response).to have_http_status(:ok)
        body = JSON.parse(response.body)
        expect(body['total_reviews']).to eq(2)
        expect(body['matching_reviews']).to eq(2)
        expect(body['density_percent']).to be_within(0.0001).of(100.0)
      end

      it "before date" do
        get '/api/v1/keyword_density', params: {
          app_id: 'com.test.app',
          end_date: '2025-01-20',
          term: 'addictive'
        }
        expect(response).to have_http_status(:ok)
        body = JSON.parse(response.body)
        expect(body['total_reviews']).to eq(2)
        expect(body['matching_reviews']).to eq(2)
        expect(body['density_percent']).to be_within(0.0001).of(100.0)
      end

      it "after date within a country" do
        get '/api/v1/keyword_density', params: {
          app_id: 'com.test.app',
          start_date: '2025-01-01',
          term: 'love',
          country: "US"
        }
        expect(response).to have_http_status(:ok)
        body = JSON.parse(response.body)
        expect(body['total_reviews']).to eq(2)
        expect(body['matching_reviews']).to eq(1)
        expect(body['density_percent']).to be_within(0.0001).of(50.0)
      end

      it "after date with a minimum rating" do
        get '/api/v1/keyword_density', params: {
          app_id: 'com.test.app',
          start_date: '2025-01-01',
          term: 'love',
          min_rating: 5
        }
        expect(response).to have_http_status(:ok)
        body = JSON.parse(response.body)
        expect(body['total_reviews']).to eq(2)
        expect(body['matching_reviews']).to eq(1)
        expect(body['density_percent']).to be_within(0.0001).of(50.0)
      end

      it "after date with a maximum rating" do
        get '/api/v1/keyword_density', params: {
          app_id: 'com.test.app',
          start_date: '2025-01-01',
          term: 'love',
          max_rating: 4
        }
        expect(response).to have_http_status(:ok)
        body = JSON.parse(response.body)
        expect(body['total_reviews']).to eq(2)
        expect(body['matching_reviews']).to eq(1)
        expect(body['density_percent']).to be_within(0.0001).of(50.0)
      end

      it "after date with whole word matching" do
        get '/api/v1/keyword_density', params: {
          app_id: 'com.test.app',
          start_date: '2025-01-20',
          term: 'love',
          whole_word: true
        }
        expect(response).to have_http_status(:ok)
        body = JSON.parse(response.body)
        expect(body['total_reviews']).to eq(2)
        expect(body['matching_reviews']).to eq(1)
        expect(body['density_percent']).to be_within(0.0001).of(50.0)
      end

      it "after date with sampling" do
        get '/api/v1/keyword_density', params: {
          app_id: 'com.test.app',
          start_date: '2025-01-20',
          term: 'love',
          sample: 1
        }
        expect(response).to have_http_status(:ok)
        body = JSON.parse(response.body)
        expect(body['total_reviews']).to eq(2)
        expect(body['matching_reviews']).to eq(2)
        expect(body['density_percent']).to be_within(0.0001).of(100.0)
        expect(body['sample_matches']).to eq([{'review_id' => 3, 'snippet' => 'I love this'}])
      end
    end

    it "returns density of term when term is not a singular word" do
       get '/api/v1/keyword_density', params: {
          app_id: 'com.test.app',
          start_date: '2025-01-01',
          end_date: '2025-01-31',
          term: 'addictive and fun'
        }
        expect(response).to have_http_status(:ok)
        body = JSON.parse(response.body)
        expect(body['total_reviews']).to eq(2)
        expect(body['matching_reviews']).to eq(1)
        expect(body['density_percent']).to be_within(0.0001).of(50.0)
    end
  end
end