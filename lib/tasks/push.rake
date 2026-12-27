namespace :push do
  desc "Make a pair of keys for notifications. Changing them later turns notifications off on every device."
  task keys: :environment do
    key = WebPush.generate_key
    puts "VAPID_PUBLIC_KEY=#{key.public_key}", "VAPID_PRIVATE_KEY=#{key.private_key}"
  end
end
