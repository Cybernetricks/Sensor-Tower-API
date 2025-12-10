require 'json'

namespace :reviews do
  desc "Import reviews from JSON file. Usage: rake reviews:import[path/to/reviews.json]"
  task :import, [:path] => :environment do |t, args|
    path = args[:path] || '/mnt/data/reviews.json'
    unless File.exist?(path)
      puts "File not found: #{path}"
      exit 1
    end

    file = File.read(path)
    payload = JSON.parse(file)

    reviews = payload['reviews'] || []
    inserted = 0

    ActiveRecord::Base.transaction do
      reviews.each do |r|
        # normalize keys; you can extend logic to dedupe
        Review.create!(
          app_id: r['app_id'],
          date: (r['date'].present? ? Date.parse(r['date']) : nil),
          country: r['country'],
          content: r['content'],
          rating: r['rating'],
          title: r['title']
        )
        inserted += 1
      end
    end

    puts "Imported #{inserted} reviews"
  end
end