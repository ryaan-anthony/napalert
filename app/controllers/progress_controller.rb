class ProgressController < ApplicationController
  def show
    @whole_night = params[:pickups] == "night"
    @progress = Progress.new(SleepLog.recent(baby, days: Progress::DAYS))
  end
end
