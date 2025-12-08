class Review < ApplicationRecord
  validates :app_id, presence: true
  validates :date, presence: true
end
