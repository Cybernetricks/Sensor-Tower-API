# Review Metrics API (Rails API-only)

## Requirements
- Ruby 3.4.7
- Rails 8.1.1
- SQLite (as this is local dev only)
- Bundler

## Setup
1. Clone repo
2. Install gems:
   bundle install
3 Create DB & migrate:
   rails db:create db:migrate
4. Import reviews:
   rake reviews:import[path/to/reviews.json]

## Run server
rails server -p 3000

## API - Keyword Density
GET /api/v1/keyword_density
Params:
- app_id (required)
- term (required)
- start_date (either this or end_date, YYYY-MM-DD)
- end_date (either this or start_date, YYYY-MM-DD)
- country (optional)
- min_rating (optional integer)
- min_rating (optional integer)
- whole_word (optional boolean)
- sample (optional integer default 5)

Example:
curl 'http://localhost:3000/api/v1/keyword_density?app_id=com.roblox.client&start_date=2025-01-01&end_date=2025-12-31&term=addictive'

Example response (not real):
{
  "app_id": "com.roblox.client",
  "term": "addictive",
  "start_date": "2025-01-01",
  "end_date": "2025-12-31",
  "total_reviews": 120,
  "matching_reviews": 3,
  "density_percent": 2.5,
  "sample_matches": [
    {"review_id": 123, "snippet": "I find this addictive game because..."}
  ]
}

## Tests
bundle exec rspec
