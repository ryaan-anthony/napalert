class SettingsController < ApplicationController
  def show
    @devices = current_user.push_subscriptions.order(created_at: :desc)
  end

  def update
    baby.update(params.expect(baby: %i[name born_on follow_patterns]))
    redirect_to settings_path
  end

  def step
    baby.step(params[:setting], params[:by].to_i.clamp(-15, 15))
    redirect_to settings_path
  end

  def alerts
    current_user.update!(params.expect(user: %i[notify_nap_window notify_partner_day notify_partner_night]))
    redirect_to settings_path
  end

  def sick
    baby.toggle_sick!
    redirect_back_or_to root_path
  end

  def naps
    baby.choose_naps(params[:naps].to_i.clamp(2, 3), on: Date.current)
    redirect_to root_path
  end
end
