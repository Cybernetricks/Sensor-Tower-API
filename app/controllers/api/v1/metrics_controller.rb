module Api
  module V1
    class MetricsController < ApplicationController
      # GET /api/v1/keyword_density
      # params: app_id, start_date, end_date, term, country (opt), min_rating (opt), max_rating(opt), whole_word (opt), sample (opt)
      def keyword_density
        app_id = params[:app_id]
        term   = params[:term]

        return render_bad_request("app_id and term are required") unless app_id.present? && term.present?

        start_date = parse_date(params[:start_date])
        end_date   = parse_date(params[:end_date])

        return render_bad_request("Need either start_date or end_date") unless start_date.present? || end_date.present?

        country     = params[:country]
        min_rating  = params[:min_rating]
        max_rating  = params[:max_rating]
        whole_word  = ActiveModel::Type::Boolean.new.cast(params[:whole_word]) || false
        sample_size = (params[:sample] || 5).to_i

        reviews = Review.for_app(app_id)
                         .between_dates(start_date, end_date)
                         .from_country(country)
                         .with_min_rating(min_rating)
                         .with_max_rating(max_rating)

        total = reviews.count

        if total.zero?
          render json: empty_response(app_id, term) and return
        end

        # Build case-insensitive matcher
        matcher = build_matcher(term, whole_word)

        matched = []

        reviews.where.not(content: nil).find_each(batch_size: 500) do |review|
          if matcher.match?(review.content)
            matched << {
              review_id: review.id,
              snippet: snippet_for(review.content, term)
            }
          end
        end

        matching_count = matched.size
        sample_matches = matched.first(sample_size)

        density = (matching_count.to_f / total.to_f) * 100

        render json: {
          app_id: app_id,
          term: term,
          start_date: start_date,
          end_date: end_date,
          total_reviews: total,
          matching_reviews: matching_count,
          density_percent: density.round(4),
          sample_matches: sample_matches
        }
      end

      private

      def render_bad_request(message)
        render json: { error: message }, status: :bad_request
      end

      def empty_response(app_id, term)
        {
          app_id: app_id,
          term: term,
          total_reviews: 0,
          matching_reviews: 0,
          density_percent: 0.0,
          sample_matches: []
        }
      end

      def parse_date(date_str)
        return nil unless date_str.present?
        Date.parse(date_str) rescue nil
      end

      # Build a case-insensitive regex matcher
      def build_matcher(term, whole_word)
        escaped = Regexp.escape(term)

        pattern =
          if whole_word
            "(?<!\\w)#{escaped}(?!\\w)"
          else
            escaped
          end

        Regexp.new(pattern, Regexp::IGNORECASE)
      end

      def snippet_for(content, term)
        return nil unless content && term

        haystack = content.downcase
        needle   = term.downcase

        idx = haystack.index(needle)

        unless idx
          return content.truncate(120) rescue content[0..119]
        end

        start = [idx - 30, 0].max
        excerpt = content[start, needle.length + 60]

        excerpt.gsub(/\n/, ' ')
      end
    end
  end
end