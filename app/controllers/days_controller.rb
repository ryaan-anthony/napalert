class DaysController < ApplicationController
  def show
    today = SleepLog.recent(baby, days: 3).today
    @date = params[:date] ? Date.iso8601(params[:date]) : today
    return redirect_to day_path if @date > today

    @is_today = @date == today
    entries = baby.entries.kept.where(occurred_at: (@date - 2).beginning_of_day..(@date + 3).beginning_of_day)
    @log = SleepLog.new(baby, entries.in_order.includes(:user).to_a)
  rescue Date::Error
    redirect_to day_path
  end
end
