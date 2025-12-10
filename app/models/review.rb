class Review < ApplicationRecord
  validates :app_id, presence: true
  validates :date, presence: true

  scope :for_app, ->(app_id) { where(app_id: app_id) if app_id.present? }
  scope :between_dates, ->(start_date, end_date) {
    if start_date.present? && end_date.present?
      where(date: start_date..end_date)
    elsif start_date.present?
      where('date >= ?', start_date)
    elsif end_date.present?
      where('date <= ?', end_date)
    end
  }
  scope :with_min_rating, ->(min_rating) { where('rating >= ?', min_rating) if min_rating.present? }
  scope :with_max_rating, ->(max_rating) { where('rating <= ?', max_rating) if max_rating.present? }
  scope :from_country, ->(country) { where(country: country) if country.present? }
end
