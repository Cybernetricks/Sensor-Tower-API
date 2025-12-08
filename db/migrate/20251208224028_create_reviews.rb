class CreateReviews < ActiveRecord::Migration[8.1]
  def change
    create_table :reviews do |t|
      t.string :app_id, null: false, index: true
      t.date :date, null: false, index: true
      t.string :country
      t.text :content
      t.integer :rating
      t.string :title

      t.timestamps
    end
  end
end
