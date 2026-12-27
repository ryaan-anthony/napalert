# Five weeks of made-up nights to develop against: fewer pick-ups and longer stretches as they go. Development only.
return unless Rails.env.development?

random = Random.new(7)
between = ->(low, high) { low + random.rand * (high - low) }
baby = Baby.current
baby.update!(name: "Sample", born_on: 200.days.ago)
parents = [ [ "Alex Sample", "alex@example.com" ], [ "Sam Sample", "sam@example.com" ] ].map do |name, email|
  User.find_or_create_by!(email:) { it.assign_attributes(name:, google_uid: "sample-#{email}") }
end
baby.entries.delete_all

rows = []
log = lambda do |kind, time, **details|
  rows << { baby_id: baby.id, user_id: parents.sample(random:).id, client_id: SecureRandom.uuid, kind:, occurred_at: time, place: nil, ounces: nil, **details } if time <= Time.current
end
settle = lambda do |time, minutes, pickups|
  log["shush_start", time]
  log["shush_stop", time + minutes.minutes - 20.seconds]
  pickups.times do |index|
    pickup = time + (minutes * (index + 0.6) / (pickups + 0.6)).minutes
    log["pickup", pickup]
    log["putdown", pickup + 90.seconds]
  end
end

time = SleepLog.at(Date.current - 36, 390)
log["awake", time]
36.downto(0) do |ago|
  date, early = Date.current - ago, ago / 36.0
  log["nurse", time + 12.minutes]
  naps = random.rand < 0.18 ? 2 : 3
  windows = naps == 3 ? [ 118, 132, 146, 160 ] : [ 160, 176, 192 ]
  naps.times do |index|
    time += (windows[index] + between[-10, 10]).minutes
    settle[time - 6.minutes, between[3, 6], random.rand < early * 0.6 ? 1 : 0]
    log["asleep", time, place: %w[crib crib contact swing].sample(random:)]
    time += [ between[38, 75], between[80, 112], between[30, 48] ][index].minutes
    log["awake", time]
    log["nurse", time + 15.minutes] if index < 2
  end
  time += (windows[naps] + between[-8, 8]).minutes
  log["formula", time - 35.minutes, ounces: 4]
  minutes = between[7, 12] + early * 20
  settle[time - (minutes + 1).minutes, minutes, [ (early * 5 + between[-0.8, 1.3]).round, 0 ].max]
  log["asleep", time, place: "crib"]
  morning = SleepLog.at(date + 1, 375 + random.rand(40))
  wakes = [ (1.2 + early * 2.4 + between[-0.7, 0.7]).round, 1 ].max
  wakes.times do |index|
    wake = time + (morning - time) * (index + 1) / (wakes + 1) + between[-20, 35].minutes
    awake = between[9, 24]
    log["awake", wake]
    log["nurse", wake + 3.minutes] if index == wakes - 1
    settle[wake + 4.minutes, awake * 0.5, random.rand < early * 0.9 ? 1 : 0]
    log["asleep", wake + awake.minutes, place: random.rand < 0.75 ? "crib" : "cosleep"]
  end
  log["awake", time = morning]
end
Entry.insert_all!(rows)
baby.touch
puts "#{rows.size} sample entries"
