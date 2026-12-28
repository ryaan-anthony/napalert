# Public: Google checks it for the sign-in screen, and anyone should be able to read it before signing in.
class PrivacyController < ApplicationController
  skip_before_action :require_authentication

  def show
    @contact = ENV["CONTACT_EMAIL"].presence
  end
end
