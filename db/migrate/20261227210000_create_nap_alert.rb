class CreateNapAlert < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :google_uid, null: false, index: { unique: true }
      t.string :email, null: false, index: { unique: true }
      t.string :name, null: false
      t.string :avatar_url
      t.boolean :notify_nap_window, null: false, default: true
      t.boolean :notify_partner_day, null: false, default: true
      t.boolean :notify_partner_night, null: false, default: false
      t.timestamps
    end

    create_table :push_subscriptions do |t|
      t.references :user, null: false, foreign_key: true
      t.string :endpoint, null: false, index: { unique: true }
      t.string :p256dh_key, null: false
      t.string :auth_key, null: false
      t.string :device_label
      t.timestamps
    end

    # One row. Times of day are minutes after midnight; lengths are minutes.
    create_table :babies do |t|
      t.boolean :singleton, null: false, default: true, index: { unique: true }
      t.string :name, null: false, default: ""
      t.date :born_on
      t.integer :bedtime, null: false, default: 19 * 60
      t.integer :usual_naps, null: false, default: 3
      t.integer :short_nap, null: false, default: 45
      t.integer :short_nap_cut, null: false, default: 15
      t.integer :day_sleep_guide, null: false, default: 210
      t.integer :morning_from, null: false, default: 6 * 60
      t.integer :night_from, null: false, default: 18 * 60
      t.integer :windows_3, null: false, array: true, default: [ 120, 135, 150, 165 ]
      t.integer :windows_2, null: false, array: true, default: [ 165, 180, 195 ]
      t.boolean :follow_patterns, null: false, default: true
      t.integer :chosen_naps
      t.date :chosen_on
      t.bigint :alerted_entry_id # the wake-up the last nap window alert was for
      t.timestamps
      t.check_constraint "singleton", name: "babies_only_one"
    end

    create_table :entries do |t|
      t.references :baby, null: false, foreign_key: true, index: false
      t.references :user, foreign_key: true
      t.string :client_id, null: false, index: { unique: true } # made on the phone, so a retried tap is saved once
      t.string :kind, null: false
      t.datetime :occurred_at, null: false
      t.string :place
      t.string :sleep_kind
      t.decimal :ounces, precision: 3, scale: 1
      t.boolean :unsure, null: false, default: false
      t.datetime :deleted_at
      t.timestamps
      t.index [ :baby_id, :occurred_at ]
    end

    create_table :sick_spells do |t|
      t.references :baby, null: false, foreign_key: true
      t.datetime :started_at, null: false
      t.datetime :ended_at
      t.timestamps
    end
  end
end
