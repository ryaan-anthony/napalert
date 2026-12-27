# Everything the app loads is its own: no CDNs. Inline style attributes carry chart and timeline positions.
Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src :self
    policy.script_src  :self
    policy.style_src   :self, :unsafe_inline
    policy.img_src     :self, :data
    policy.object_src  :none
    policy.base_uri    :none
    policy.frame_ancestors :none
    # Signing in posts to this app, which redirects to Google.
    policy.form_action :self, "https://accounts.google.com"
  end

  config.content_security_policy_nonce_generator = ->(_request) { SecureRandom.base64(16) }
  config.content_security_policy_nonce_directives = %w[script-src]
end
