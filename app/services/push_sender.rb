# Sends one notification to every device of the given users. A device that fails never stops the others.
class PushSender
  # How long a push service keeps an alert for a phone that is offline. Later than this it is no longer useful.
  TTL = 10.minutes.to_i
  NETWORK_ERRORS = [ Net::OpenTimeout, Net::ReadTimeout, Errno::ECONNREFUSED, Errno::ECONNRESET, SocketError, OpenSSL::SSL::SSLError ].freeze

  def self.configured? = ENV["VAPID_PUBLIC_KEY"].present? && ENV["VAPID_PRIVATE_KEY"].present? && ENV["VAPID_SUBJECT"].present?

  # `tag` replaces an earlier notification of the same sort instead of stacking up.
  def initialize(title:, body:, tag:)
    @payload = JSON.generate(title:, body:, tag:, path: "/")
  end

  def deliver_to(users)
    return Rails.logger.error("PushSender: VAPID_PUBLIC_KEY, VAPID_PRIVATE_KEY and VAPID_SUBJECT must be set; nothing sent") unless self.class.configured?

    # Removing an address from ALLOWED_EMAILS ends its alerts too.
    allowed = users.select { User.allowed?(it.email) }
    PushSubscription.where(user: allowed).find_each { deliver(it) }
  end

  private

  def deliver(subscription)
    WebPush.payload_send(
      endpoint: subscription.endpoint, message: @payload, p256dh: subscription.p256dh_key, auth: subscription.auth_key,
      vapid: { subject: ENV["VAPID_SUBJECT"], public_key: ENV["VAPID_PUBLIC_KEY"], private_key: ENV["VAPID_PRIVATE_KEY"] },
      ttl: TTL, urgency: "high", open_timeout: 5, read_timeout: 5
    )
  rescue WebPush::ExpiredSubscription, WebPush::InvalidSubscription
    subscription.destroy
  rescue WebPush::ResponseError => e
    # A push service refusing every send (a bad VAPID token, say) is otherwise invisible: the job succeeds and nothing arrives.
    Rails.logger.error("PushSender: #{e.host} answered #{e.response&.code} for subscription #{subscription.id}")
    Rails.error.report(e, handled: true, source: "push", context: { subscription_id: subscription.id, push_host: e.host, status: e.response&.code })
  rescue WebPush::Error, ArgumentError, OpenSSL::PKey::PKeyError, *NETWORK_ERRORS => e
    Rails.logger.error("PushSender: #{e.class} for subscription #{subscription.id}")
  end
end
