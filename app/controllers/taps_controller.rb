# The big buttons. The phone sends when it was tapped and an id of its own, so a tap made with no signal arrives late
# but correct, and one sent twice is saved once.
class TapsController < ApplicationController
  # The "log it earlier" sheet.
  def new
    @kind = params[:kind].presence_in(Entry::KINDS.keys) or return head(:not_found)
    @entry = baby.entries.new(kind: @kind, occurred_at: Time.current, ounces: (4 if @kind == "formula"))
  end

  def create
    tap = Tap.new(baby:, user: current_user, **tap_params).save
    PartnerPushJob.perform_later(tap.entry) if tap.saved? && tap.entry.sleep?
    render json: response_for(tap), status: tap.invalid? ? :unprocessable_content : :ok
  end

  private

  def tap_params
    values = params.expect(tap: %i[kind at local_time client_id ounces])
    at = if values[:local_time].present? then Time.zone.strptime(values[:local_time], "%Y-%m-%dT%H:%M")
    else Time.zone.at(Float(values[:at]) / 1000)
    end
    { kind: values[:kind].to_s, at:, client_id: values[:client_id].to_s, ounces: values[:ounces].presence }
  rescue ArgumentError, TypeError, RangeError
    raise ActionController::BadRequest, "at is not a time"
  end

  def response_for(tap)
    case tap.status
    when :saved, :repeated then { toast: toast(tap.text, undo: [ tap.entry ], edit: tap.entry) }
    when :already then { toast: { text: tap.text } }
    when :missed then { sheet: new_missed_entry_path(kind: tap.kind, at: (tap.at.to_f * 1000).round, client_id: tap.client_id) }
    else { toast: { text: tap.text } }
    end
  end
end
