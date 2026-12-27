# Tells the other parent she fell asleep or woke up, if they want to know at this time of day.
class PartnerPushJob < ApplicationJob
  RECENT = 10.minutes
  discard_on ActiveJob::DeserializationError

  def perform(entry)
    return if entry.deleted_at || entry.occurred_at < RECENT.ago # backdated: no longer news

    baby = entry.baby
    minute = SleepLog.minute_of(entry.occurred_at)
    night = minute >= baby.night_from || minute < baby.morning_from
    others = User.where.not(id: entry.user_id).where(night ? { notify_partner_night: true } : { notify_partner_day: true })
    name = baby.name.presence || "Baby"
    body = [ entry.occurred_at.in_time_zone.strftime("%-l:%M %p"), entry.user&.first_name ].compact.join(", ")
    PushSender.new(title: "#{name} #{entry.asleep? ? "fell asleep" : "woke up"}", body:, tag: "sleep").deliver_to(others)
  end
end
