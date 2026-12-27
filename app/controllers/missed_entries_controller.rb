# "Woke up" when she was already awake means a "Fell asleep" was forgotten, and the other way round. Asks for the
# missing time and logs both.
class MissedEntriesController < ApplicationController
  before_action :find_gap

  def new
  end

  def create
    missed = baby.entries.new(user: current_user, kind: @missed_kind)
    params[:ago].present? ? missed.occurred_at = @at - params[:ago].to_i.minutes : missed.local_time = params[:local_time]
    unless missed.occurred_at&.between?(@before.occurred_at, @at)
      @error = "Pick a time between #{clock(@before.occurred_at)} and #{clock(@at)}."
      return render :new, status: :unprocessable_content
    end

    tapped = baby.entries.new(user: current_user, kind: @kind, occurred_at: @at, client_id: params[:client_id].presence)
    Entry.transaction { [ missed, tapped ].each(&:save!) }
    PartnerPushJob.perform_later(tapped)
    refresh_with "Both logged", undo: [ missed, tapped ]
  end

  private

  def find_gap
    @kind = params[:kind].presence_in(%w[asleep awake]) or return head(:not_found)
    @at = [ Time.zone.at(params[:at].to_i / 1000.0), Time.current ].min
    @before = SleepLog.recent(baby, now: @at).state_at(@at)
    return refresh_with("That's already sorted out") unless @before&.kind == @kind

    @missed_kind = @kind == "awake" ? "asleep" : "awake"
  end
end
