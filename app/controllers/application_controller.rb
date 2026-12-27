class ApplicationController < ActionController::Base
  allow_browser versions: :modern
  stale_when_importmap_changes

  before_action :require_authentication
  helper_method :current_user, :baby

  private

  def require_authentication
    return if current_user

    session[:return_to] = request.fullpath if request.get? && request.format.html? && !request.xhr? && !turbo_frame_request?
    respond_to do |format|
      format.json { head :unauthorized } # a tap from a signed-out phone stays queued there
      format.any  { redirect_to login_path }
    end
  end

  # Checked against ALLOWED_EMAILS on every request, so removing an address signs it out.
  def current_user
    return @current_user if defined?(@current_user)

    user = User.find_by(id: session[:user_id]) if session[:user_id]
    @current_user = (user if user && User.allowed?(user.email))
  end

  def baby = @baby ||= Baby.current

  # Ends a sheet: shows the toast, and the page underneath refreshes in place. The toast travels with this answer rather
  # than in the flash, which whichever page is asked for next would use up.
  def refresh_with(text, undo: [], restore: [], edit: nil)
    message = toast(text, undo:, restore:, edit:)
    respond_to do |format|
      format.turbo_stream { render turbo_stream: [ turbo_stream.append("toasts", partial: "shared/toast", locals: { message: }), turbo_stream.refresh(request_id: nil) ] }
      format.html do
        flash[:toast] = message
        redirect_back_or_to root_path
      end
    end
  end

  def toast(text, undo: [], restore: [], edit: nil)
    { text:, undo: undo.map(&:id), restore: restore.map(&:id), edit: edit&.id }.compact_blank
  end

  def clock(time) = helpers.clock(time)
end
