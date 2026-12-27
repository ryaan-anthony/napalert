class EntriesController < ApplicationController
  before_action :find_entry, only: %i[edit update destroy place]

  def new
    date = Date.iso8601(params[:date]) if params[:date].present?
    @entry = baby.entries.new(kind: "asleep", occurred_at: date ? SleepLog.at(date, 720) : Time.current)
  end

  def create
    @entry = baby.entries.new(entry_params.merge(user: current_user))
    save_or_show(:new, "#{@entry.label} added") { @entry.save }
  end

  def edit
  end

  def update
    save_or_show(:edit, "Saved") { @entry.update(entry_params.except(:kind)) }
  end

  def place
    @entry.update!(place: (params[:place] unless @entry.place == params[:place]))
    redirect_to root_path
  end

  def destroy
    @entry.update!(deleted_at: Time.current)
    refresh_with "#{@entry.label} deleted", restore: [ @entry ]
  end

  def undo
    chosen.each { it.update!(deleted_at: Time.current) }
    head :no_content
  end

  def restore
    chosen.each { it.update!(deleted_at: nil) }
    head :no_content
  end

  def export
    export = EntryExport.new(baby)
    respond_to do |format|
      format.csv  { send_data export.csv, filename: "sleep-log-#{Date.current}.csv" }
      format.json { send_data export.json, filename: "sleep-log-#{Date.current}.json" }
    end
  end

  def import
    count = EntryImport.new(baby, params[:file]&.read).call
    refresh_with count.zero? ? "Nothing new in that file" : "#{helpers.pluralize(count, "entry")} imported"
  rescue EntryImport::Unreadable => e
    refresh_with e.message
  end

  private

  def find_entry = @entry = baby.entries.kept.find(params[:id])
  def chosen = baby.entries.where(id: Array(params[:ids]).first(5))
  def entry_params = params.expect(entry: %i[kind local_time place sleep_kind ounces unsure])

  def save_or_show(form, text)
    return refresh_with(text) if yield

    render form, status: :unprocessable_content
  end
end
