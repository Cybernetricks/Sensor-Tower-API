module Api
  module V1
    class MetricsController < ApplicationController
      # GET /api/v1/keyword_density
      # params: app_id, start_date, end_date, term, country (opt), min_rating (opt), whole_word (opt), case_sensitive (opt), sample (opt)
      def keyword_density
        app_id = params[:app_id]
        term = params[:term]
        return render_bad_request("app_id and term are required") unless app_id.present? && term.present?

        start_date = parse_date(params[:start_date])
        end_date = parse_date(params[:end_date])
        return render_bad_request("Need either start_date or end_date") unless start_date.present? || end_date.present?

        country = params[:country]
        min_rating = params[:min_rating]
        whole_word = ActiveModel::Type::Boolean.new.cast(params[:whole_word]) || false
        case_sensitive = ActiveModel::Type::Boolean.new.cast(params[:case_sensitive]) || false
        sample_size = (params[:sample] || 5).to_i

        reviews = Review.for_app(app_id)
                        .between_dates(start_date, end_date)
                        .from_country(country)
                        .with_min_rating(min_rating)

        total = reviews.count

        if total.zero?
          render json: {
            app_id: app_id,
            term: term,
            total_reviews: 0,
            matching_reviews: 0,
            density_percent: 0.0,
            sample_matches: []
          } and return
        end

        # Efficient approach: fetch only content and id
        matches_relation = reviews.where("content IS NOT NULL")
                                  .where(build_sql_like_clause(term, whole_word, case_sensitive), *build_sql_like_bindings(term, whole_word, case_sensitive))

        # If whole_word / complex regex requested, we handle in Ruby fallback for correctness
        if whole_word || !case_sensitive
          # We'll fetch and match in Ruby for precise control
          matched = []
          reviews.where.not(content: nil).find_each(batch_size: 500) do |r|
            content_to_check = case_sensitive ? r.content : r.content.to_s.downcase
            candidate_term = case_sensitive ? term : term.downcase
            matched << { id: r.id, snippet: snippet_for(r.content, candidate_term, case_sensitive) } if ruby_match?(content_to_check, candidate_term, whole_word)
          end
          matching_count = matched.size
          sample_matches = matched.first(sample_size).map { |m| { review_id: m[:id], snippet: m[:snippet] } }
        else
          matching_count = matches_relation.count
          # sample matches by random select
          sample_matches = matches_relation.order('RANDOM()').limit(sample_size).map do |r|
            { review_id: r.id, snippet: snippet_for(r.content, term, case_sensitive) }
          end
        end

        density = (matching_count.to_f / total.to_f) * 100.0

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

      # Additional endpoint: monthly trend (extension) can be added here

      private

      def render_bad_request(msg)
        render json: { error: msg }, status: :bad_request
      end

      def parse_date(date_str)
        return nil unless date_str.present?
        Date.parse(date_str) rescue nil
      end

      # Simple SQL LIKE-based where clause builder for speed (only used when case_sensitive true and not whole_word)
      def build_sql_like_clause(term, whole_word, case_sensitive)
        if case_sensitive
          "content LIKE ?"
        else
          "LOWER(content) LIKE ?"
        end
      end

      def build_sql_like_bindings(term, whole_word, case_sensitive)
        like_term = "%#{term}%"
        [like_term]
      end

      # ruby matching for whole_word and case-insensitive
      def ruby_match?(content, term, whole_word)
        return false unless content && term
        if whole_word
          # use word boundary regex (escaped)
          /(?<!\w)#{Regexp.escape(term)}(?!\w)/i.match?(content)
        else
          content.include?(term)
        end
      end

      def snippet_for(content, term, case_sensitive=false)
        return nil unless content && term
        hay = case_sensitive ? content : content.downcase
        needle = case_sensitive ? term : term.downcase
        idx = hay.index(needle)
        if idx
          start_idx = [0, idx - 30].max
          excerpt = content[start_idx, (needle.length + 60)]
          excerpt.gsub(/\n/, ' ')
        else
          content.truncate(120) rescue content[0..119]
        end
      end
    end
  end
end