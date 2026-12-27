# Runs every minute (config/recurring.yml). Looking again each time, rather than scheduling an alert when she wakes, means
# an edited wake-up, a changed window or a sick day needs no rescheduling. One alert for each time she wakes.
class NapWindowJob < ApplicationJob
  LEAD = 10.minutes

  def perform
    baby = Baby.current
    log = SleepLog.recent(baby)
    shape = DayPlan.for(log)&.main
    return unless shape&.due_at && log.last.awake?
    return unless Time.current.between?(shape.due_at - LEAD, shape.due_at)
    # The update decides who sends when two of these overlap. Not a change to show, so the version stays as it is.
    return if Baby.where(id: baby.id).where("alerted_entry_id IS DISTINCT FROM ?", log.last.id).update_all(alerted_entry_id: log.last.id).zero?

    what = shape.bedtime_next? ? "Bedtime" : "Nap"
    time = shape.due_at.strftime("%-l:%M %p")
    PushSender.new(title: "#{what} window opening soon", body: "Around #{time}", tag: "window").deliver_to(User.where(notify_nap_window: true))
  end
end
