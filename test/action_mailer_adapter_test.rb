# frozen_string_literal: true

require "test_helper"
require "action_controller"
require File.expand_path("../app/mailers/recording_studio_notifications_email/notification_mailer", __dir__)

class ActionMailerAdapterTest < Minitest::Test
  GENERIC_LABEL_KEY = "recording_studio.notifications.types.generic.label"
  TYPE_COPY = {
    title_key: GENERIC_LABEL_KEY,
    body_key: "recording_studio.notifications.types.generic.description",
    trigger_key: GENERIC_LABEL_KEY,
    params: []
  }.freeze
  Recipient = Struct.new(:id, :email, keyword_init: true)
  LocalizedNotice = Struct.new(
    :id, :notification_type, :title_key, :body_key, :recipient, :url,
    keyword_init: true
  ) do
    def to_param
      id
    end

    def title
      I18n.t(title_key)
    end

    def body
      I18n.t(body_key)
    end
  end
  Notification = Struct.new(:id, :notification_type, :title, :recipient, keyword_init: true) do
    def to_param
      id
    end
  end
  Delivery = Struct.new(:id)

  class FakeMessage
    attr_reader :delivered

    def deliver_now
      @delivered = true
      self
    end
  end

  class FakeMailer
    class << self
      attr_reader :params, :action

      def with(**params)
        @params = params
        self
      end

      def notification
        @action = :notification
        FakeMessage.new
      end

      def rollup
        @action = :rollup
        FakeMessage.new
      end

      def reset!
        @params = nil
        @action = nil
      end
    end
  end

  def setup
    @configuration = RecordingStudioNotificationsEmail::Configuration.new
    @configuration.from = "notifications@example.test"
    @configuration.mailer_class = FakeMailer
    @configuration.message_verifier = ActiveSupport::MessageVerifier.new("b" * 64, serializer: JSON)
    @reply_key = ActiveSupport::KeyGenerator.new("b" * 64, iterations: 1)
    @configuration.message_id_domain = "mail.example.test"
    @adapter = RecordingStudioNotificationsEmail::ActionMailerAdapter.new(configuration: @configuration)
    FakeMailer.reset!
    @suppressed = ->(_address) { false }
  end

  def teardown
    RecordingStudioNotifications.notification_types.clear!
  end

  def run
    RecordingStudioNotificationsEmail::Suppression.stub(:suppressed?, ->(address) { @suppressed.call(address) }) do
      super
    end
  end

  def test_tracked_notification_path_is_the_absolute_notification_url
    notification = build_notification
    open_url = nil

    with_local_open_routes do
      with_mailer_host do
        open_url = RecordingStudioNotifications.notification_url(notification)
        @adapter.deliver(notification: notification, delivery: Delivery.new("delivery-1"))
      end
    end

    assert_equal "https://mail.example/notifications/notification-1/open", open_url
    assert_equal open_url, FakeMailer.params.fetch(:tracked_notification_path)
    assert_equal :notification, FakeMailer.action
  end

  def test_missing_host_raises_during_deliver
    error = assert_raises(ArgumentError) do
      with_local_open_routes do
        with_mailer_host(host: nil) do
          @adapter.deliver(notification: build_notification, delivery: Delivery.new("delivery-1"))
        end
      end
    end

    assert_match(/notification_url is absolute/, error.message)
    assert_nil FakeMailer.action
  end

  def test_tracked_notification_path_is_omitted_when_the_route_cannot_be_built
    route_set = ActionDispatch::Routing::RouteSet.new
    route_set.draw do
      get "notifications/:id/open/:extra", as: :open_notification, to: "notifications#open"
    end

    RecordingStudioNotifications::Engine.stub(:routes, route_helpers_for(route_set)) do
      with_mailer_host do
        @adapter.deliver(notification: build_notification, delivery: Delivery.new("delivery-1"))
      end
    end

    assert_nil FakeMailer.params.fetch(:tracked_notification_path)
    assert_equal :notification, FakeMailer.action
  end

  def test_delivers_with_normalized_event_and_signed_reference
    notification = build_notification

    message = with_absolute_open_link do
      @adapter.deliver(notification: notification, delivery: Delivery.new("delivery-1"))
    end

    assert message.delivered
    assert_equal :notification, FakeMailer.action
    assert_equal "person@example.test", FakeMailer.params.fetch(:to)
    assert_equal "notifications@example.test", FakeMailer.params.fetch(:from)
    assert_instance_of RecordingStudioNotificationsEmail::Event, FakeMailer.params.fetch(:event)
    assert RecordingStudioNotificationsEmail::DeliveryToken.verify(
      FakeMailer.params.fetch(:correlation_reference),
      configuration: @configuration
    )
  end

  def test_individual_delivery_uses_registered_template_path
    register_email_templates(
      :comment,
      individual_mailer: "notification_mailer/individual/comment"
    )

    with_absolute_open_link do
      @adapter.deliver(notification: build_notification, delivery: Delivery.new("delivery-1"))
    end

    assert_equal "notification_mailer/individual/comment", FakeMailer.params.fetch(:template_path)
  end

  def test_individual_delivery_falls_back_to_the_bundled_template
    RecordingStudioNotifications.register_notification_type(:comment, label_key: GENERIC_LABEL_KEY, **TYPE_COPY)

    with_absolute_open_link do
      @adapter.deliver(notification: build_notification, delivery: Delivery.new("delivery-1"))
    end

    assert_equal RecordingStudioNotificationsEmail::Configuration::DEFAULT_TEMPLATE,
                 FakeMailer.params.fetch(:template_path)
  end

  def test_parent_type_registration_supplies_individual_and_rollup_template_paths
    definition = register_email_templates(
      :adapter_template_paths,
      individual_mailer: "notification_mailer/individual/adapter_template_paths",
      rollup_mailer: "notification_mailer/rollup/adapter_template_paths"
    )

    assert_equal "notification_mailer/individual/adapter_template_paths",
                 definition.channel_options.dig(:email, :individual_mailer)
    assert_equal "notification_mailer/rollup/adapter_template_paths",
                 definition.channel_options.dig(:email, :rollup_mailer)

    with_absolute_open_link do
      @adapter.deliver(
        notification: build_notification(notification_type: :adapter_template_paths),
        delivery: Delivery.new("delivery-1")
      )
    end
    assert_equal "notification_mailer/individual/adapter_template_paths", FakeMailer.params.fetch(:template_path)

    @adapter.deliver_rollup(
      notifications: [build_notification(id: "notification-2", notification_type: :adapter_template_paths)],
      deliveries: [Delivery.new("delivery-2")],
      rollup_key: "weekly/person/adapter-template-paths",
      cadence: :weekly,
      period_starts_at: Time.now,
      period_ends_at: Time.now,
      idempotency_key: "weekly/person/adapter-template-paths"
    )
    assert_equal "notification_mailer/rollup/adapter_template_paths", FakeMailer.params.fetch(:template_path)
  end

  def test_suppressed_recipient_is_not_delivered
    @suppressed = ->(address) { address == "person@example.test" }

    error = assert_raises(RecordingStudioNotificationsEmail::SuppressedRecipientError) do
      @adapter.deliver(notification: build_notification, delivery: Delivery.new("delivery-1"))
    end

    assert_equal "email recipient is suppressed", error.message
    assert_nil FakeMailer.action
  end

  def test_suppressed_rollup_recipient_is_not_delivered
    recipient = Recipient.new(id: "person-1", email: "person@example.test")
    @suppressed = ->(_address) { true }

    assert_raises(RecordingStudioNotificationsEmail::SuppressedRecipientError) do
      @adapter.deliver_rollup(
        notifications: [build_notification(recipient: recipient)],
        deliveries: [Delivery.new("delivery-1")],
        rollup_key: "weekly/person",
        cadence: :weekly,
        period_starts_at: Time.now,
        period_ends_at: Time.now
      )
    end

    assert_nil FakeMailer.action
  end

  def test_multiple_reply_to_addresses_are_preserved
    @configuration.reply_to = ["one@example.test", "two@example.test"]

    with_absolute_open_link do
      @adapter.deliver(notification: build_notification, delivery: Delivery.new("delivery-1"))
    end

    assert_equal ["one@example.test", "two@example.test"], FakeMailer.params.fetch(:reply_to)
  end

  def test_missing_from_fails_before_sending
    @configuration.from = nil

    error = assert_raises(RecordingStudioNotificationsEmail::DeliveryError) do
      @adapter.deliver(notification: build_notification, delivery: Delivery.new("delivery-1"))
    end

    assert_match(/configure .*from/, error.message)
  end

  def test_invalid_from_or_reply_to_is_rejected
    @configuration.from = "not-an-address"
    assert_raises(RecordingStudioNotificationsEmail::DeliveryError) do
      @adapter.deliver(notification: build_notification, delivery: Delivery.new("delivery-1"))
    end

    @configuration.from = "notifications@example.test"
    @configuration.reply_to = "support@example.test\nBcc: victim@example.test"
    assert_raises(RecordingStudioNotificationsEmail::DeliveryError) do
      @adapter.deliver(notification: build_notification, delivery: Delivery.new("delivery-1"))
    end
  end

  def test_missing_recipient_email_fails_explicitly
    notification = build_notification(recipient: Recipient.new(email: nil))

    assert_raises(RecordingStudioNotificationsEmail::DeliveryError) do
      @adapter.deliver(notification: notification, delivery: Delivery.new("delivery-1"))
    end
  end

  def test_rollup_requires_matching_notifications_and_deliveries
    assert_raises(ArgumentError) do
      @adapter.deliver_rollup(
        notifications: [build_notification],
        deliveries: [],
        rollup_key: "weekly/person",
        cadence: :weekly,
        period_starts_at: Time.now,
        period_ends_at: Time.now,
        idempotency_key: "weekly/person"
      )
    end
  end

  def test_rollup_delivers_one_message_for_one_recipient
    recipient = Recipient.new(id: "person-1", email: "person@example.test")
    notifications = [
      build_notification(id: "notification-1", recipient: recipient),
      build_notification(id: "notification-2", recipient: recipient)
    ]
    deliveries = [Delivery.new("delivery-1"), Delivery.new("delivery-2")]

    message = @adapter.deliver_rollup(
      notifications: notifications,
      deliveries: deliveries,
      rollup_key: "weekly/person",
      cadence: :weekly,
      period_starts_at: Time.now,
      period_ends_at: Time.now,
      idempotency_key: "weekly/person"
    )

    assert message.delivered
    assert_equal :rollup, FakeMailer.action
    assert_equal 2, FakeMailer.params.fetch(:events).size
    reference = RecordingStudioNotificationsEmail::DeliveryToken.verify(
      FakeMailer.params.fetch(:correlation_reference),
      configuration: @configuration
    )
    assert_equal %w[notification-1 notification-2], reference.notification_ids
    assert_equal %w[delivery-1 delivery-2], reference.delivery_ids
    assert_match(/\A<rsne-[0-9a-f]{64}@mail\.example\.test>\z/, FakeMailer.params.fetch(:message_id))
  end

  def test_rollup_delivery_uses_registered_template_path
    recipient = Recipient.new(id: "person-1", email: "person@example.test")
    notifications = [build_notification(id: "notification-1", recipient: recipient)]

    register_email_templates(:comment, rollup_mailer: "notification_mailer/rollup/comment")
    @adapter.deliver_rollup(
      notifications: notifications,
      deliveries: [Delivery.new("delivery-1")],
      rollup_key: "weekly/person/comment",
      cadence: :weekly,
      period_starts_at: Time.now,
      period_ends_at: Time.now,
      idempotency_key: "weekly/person/comment"
    )

    assert_equal "notification_mailer/rollup/comment", FakeMailer.params.fetch(:template_path)
  end

  def test_rollup_delivery_falls_back_to_the_bundled_template
    recipient = Recipient.new(id: "person-1", email: "person@example.test")
    notifications = [build_notification(id: "notification-1", recipient: recipient)]

    RecordingStudioNotifications.register_notification_type(:comment, label_key: GENERIC_LABEL_KEY, **TYPE_COPY)
    @adapter.deliver_rollup(
      notifications: notifications,
      deliveries: [Delivery.new("delivery-1")],
      rollup_key: "weekly/person/comment",
      cadence: :weekly,
      period_starts_at: Time.now,
      period_ends_at: Time.now,
      idempotency_key: "weekly/person/comment"
    )

    assert_equal RecordingStudioNotificationsEmail::Configuration::DEFAULT_ROLLUP_TEMPLATE,
                 FakeMailer.params.fetch(:template_path)
  end

  def test_rollup_delivery_rejects_mixed_notification_types
    recipient = Recipient.new(id: "person-1", email: "person@example.test")
    notifications = [
      build_notification(id: "notification-1", recipient: recipient),
      build_notification(id: "notification-2", recipient: recipient).tap do |notification|
        notification.notification_type = :page_created
      end
    ]

    error = assert_raises(RecordingStudioNotificationsEmail::DeliveryError) do
      @adapter.deliver_rollup(
        notifications: notifications,
        deliveries: [Delivery.new("delivery-1"), Delivery.new("delivery-2")],
        rollup_key: "weekly/person",
        cadence: :weekly,
        period_starts_at: Time.now,
        period_ends_at: Time.now,
        idempotency_key: "weekly/person"
      )
    end

    assert_match(/share one notification type/, error.message)
  end

  def test_rollup_canonicalizes_multi_address_recipients
    recipient = Recipient.new(id: "team-1", email: ["one@example.test", "two@example.test"])
    notifications = [
      build_notification(
        id: "notification-1",
        recipient: recipient
      ),
      build_notification(
        id: "notification-2",
        recipient: recipient
      )
    ]

    message = @adapter.deliver_rollup(
      notifications: notifications,
      deliveries: [Delivery.new("delivery-1"), Delivery.new("delivery-2")],
      rollup_key: "weekly/team",
      cadence: :weekly,
      period_starts_at: Time.now,
      period_ends_at: Time.now,
      idempotency_key: "weekly/team"
    )

    assert message.delivered
  end

  def test_rollup_rejects_distinct_recipients_even_when_emails_match
    notifications = [
      build_notification(
        id: "notification-1",
        recipient: Recipient.new(id: "person-1", email: "person@example.test")
      ),
      build_notification(
        id: "notification-2",
        recipient: Recipient.new(id: "person-2", email: "person@example.test")
      )
    ]

    assert_raises(RecordingStudioNotificationsEmail::DeliveryError) do
      @adapter.deliver_rollup(
        notifications: notifications,
        deliveries: [Delivery.new("delivery-1"), Delivery.new("delivery-2")],
        rollup_key: "weekly/person",
        cadence: :weekly,
        period_starts_at: Time.now,
        period_ends_at: Time.now,
        idempotency_key: "weekly/person"
      )
    end
  end

  def test_rollup_rejects_equivalent_recipients_with_conflicting_addresses
    notifications = [
      build_notification(
        id: "notification-1",
        recipient: Recipient.new(id: "person-1", email: "current@example.test")
      ),
      build_notification(
        id: "notification-2",
        recipient: Recipient.new(id: "person-1", email: "stale@example.test")
      )
    ]

    error = assert_raises(RecordingStudioNotificationsEmail::DeliveryError) do
      @adapter.deliver_rollup(
        notifications: notifications,
        deliveries: [Delivery.new("delivery-1"), Delivery.new("delivery-2")],
        rollup_key: "weekly/person",
        cadence: :weekly,
        period_starts_at: Time.now,
        period_ends_at: Time.now,
        idempotency_key: "weekly/person"
      )
    end

    assert_match(/one email address/, error.message)
  end

  def test_replyable_delivery_sets_a_per_delivery_reply_address
    @configuration.reply_domain = "reply.example.test"
    @configuration.reply_to = "support@example.test"
    delivery = Delivery.new("11111111-1111-4111-8111-111111111111")

    with_replyable(:comment) do
      with_absolute_open_link do
        @adapter.deliver(notification: build_notification, delivery: delivery)
      end
    end

    address = FakeMailer.params.fetch(:reply_to)
    local = address.split("@").first

    assert_equal "reply.example.test", address.split("@").last
    assert_operator local.length, :<=, 64
    verified = with_mailer_host do
      RecordingStudioNotificationsEmail::ReplyAddress.verify(address, configuration: @configuration)
    end
    assert_equal delivery.id, verified
    refute_equal "support@example.test", address
  end

  def test_non_replyable_delivery_keeps_the_static_reply_to
    @configuration.reply_domain = "reply.example.test"
    @configuration.reply_to = "support@example.test"

    with_replyable(nil) do
      with_absolute_open_link do
        @adapter.deliver(
          notification: build_notification,
          delivery: Delivery.new("11111111-1111-4111-8111-111111111111")
        )
      end
    end

    assert_equal "support@example.test", FakeMailer.params.fetch(:reply_to)
  end

  def test_replyable_delivery_without_a_reply_domain_keeps_the_static_reply_to
    @configuration.reply_to = "support@example.test"

    with_replyable(:comment) do
      with_absolute_open_link do
        @adapter.deliver(
          notification: build_notification,
          delivery: Delivery.new("11111111-1111-4111-8111-111111111111")
        )
      end
    end

    assert_equal "support@example.test", FakeMailer.params.fetch(:reply_to)
  end

  def test_thread_key_sets_threading_headers_without_the_raw_key
    notification = build_notification
    notification.define_singleton_method(:thread_key) { "secret-thread" }
    digest = OpenSSL::Digest::SHA256.hexdigest("secret-thread")
    expected = "<rsne-thread-#{digest}@mail.example.test>"

    with_absolute_open_link do
      @adapter.deliver(notification: notification, delivery: Delivery.new("delivery-1"))
    end

    assert_equal expected, FakeMailer.params.fetch(:in_reply_to)
    assert_equal expected, FakeMailer.params.fetch(:references)
    assert_match(/\A<rsne-[0-9a-f]{64}@mail\.example\.test>\z/, FakeMailer.params.fetch(:message_id))
    refute_includes expected, "secret-thread"
  end

  def test_missing_thread_key_omits_threading_headers
    with_absolute_open_link do
      @adapter.deliver(notification: build_notification, delivery: Delivery.new("delivery-1"))
    end

    assert_nil FakeMailer.params.fetch(:in_reply_to)
    assert_nil FakeMailer.params.fetch(:references)
  end

  def test_suppressed_replyable_recipient_is_not_delivered
    @configuration.reply_domain = "reply.example.test"
    @suppressed = ->(address) { address == "person@example.test" }

    error = with_replyable(:comment) do
      assert_raises(RecordingStudioNotificationsEmail::SuppressedRecipientError) do
        @adapter.deliver(
          notification: build_notification,
          delivery: Delivery.new("11111111-1111-4111-8111-111111111111")
        )
      end
    end

    assert_equal "email recipient is suppressed", error.message
    assert_nil FakeMailer.action
  end

  def test_rollup_of_many_deliveries_keeps_the_static_reply_to_and_shares_one_thread
    @configuration.reply_domain = "reply.example.test"
    @configuration.reply_to = "support@example.test"
    recipient = Recipient.new(id: "person-1", email: "person@example.test")
    notifications = [
      build_notification(id: "notification-1", recipient: recipient),
      build_notification(id: "notification-2", recipient: recipient)
    ]
    notifications.each { |notification| notification.define_singleton_method(:thread_key) { "same-thread" } }
    digest = OpenSSL::Digest::SHA256.hexdigest("same-thread")

    with_replyable(:comment) do
      @adapter.deliver_rollup(
        notifications: notifications,
        deliveries: [
          Delivery.new("11111111-1111-4111-8111-111111111111"),
          Delivery.new("22222222-2222-4222-8222-222222222222")
        ],
        rollup_key: "weekly/person",
        cadence: :weekly,
        period_starts_at: Time.now,
        period_ends_at: Time.now,
        idempotency_key: "weekly/person"
      )
    end

    assert_equal "support@example.test", FakeMailer.params.fetch(:reply_to)
    assert_equal "<rsne-thread-#{digest}@mail.example.test>", FakeMailer.params.fetch(:in_reply_to)
    refute_includes FakeMailer.params.fetch(:in_reply_to), "same-thread"
  end

  def test_rollup_with_mixed_thread_keys_omits_threading_headers
    recipient = Recipient.new(id: "person-1", email: "person@example.test")
    first = build_notification(id: "notification-1", recipient: recipient)
    second = build_notification(id: "notification-2", recipient: recipient)
    first.define_singleton_method(:thread_key) { "one-thread" }
    second.define_singleton_method(:thread_key) { "other-thread" }

    @adapter.deliver_rollup(
      notifications: [first, second],
      deliveries: [Delivery.new("delivery-1"), Delivery.new("delivery-2")],
      rollup_key: "weekly/person",
      cadence: :weekly,
      period_starts_at: Time.now,
      period_ends_at: Time.now,
      idempotency_key: "weekly/person"
    )

    assert_nil FakeMailer.params.fetch(:in_reply_to)
    assert_nil FakeMailer.params.fetch(:references)
  end

  def test_recipient_locale_renders_the_translated_title_in_subject_and_body
    previous_locales = I18n.available_locales
    previous_delivery_method = ActionMailer::Base.delivery_method
    recipient = Recipient.new(id: "person-fr", email: "person@example.test")
    recipient.define_singleton_method(:locale) { :fr }
    notice = LocalizedNotice.new(
      id: "notification-fr",
      notification_type: :comment,
      title_key: "recording_studio_notifications_email.test.notice.title",
      body_key: "recording_studio_notifications_email.test.notice.body",
      recipient: recipient,
      url: nil
    )
    I18n.available_locales = %i[en fr]
    I18n.backend.store_translations(:en, locale_notice("English title", "English body"))
    I18n.backend.store_translations(:fr, locale_notice("Nouveau commentaire", "Un message utile"))
    ActionMailer::Base.delivery_method = :test
    ActionMailer::Base.perform_deliveries = true
    ActionMailer::Base.deliveries.clear
    RecordingStudioNotificationsEmail::NotificationMailer.prepend_view_path(
      RecordingStudioNotificationsEmail::Engine.root.join("app/views")
    )
    @configuration.mailer_class = RecordingStudioNotificationsEmail::NotificationMailer

    with_unsubscribe_helpers do
      with_absolute_open_link do
        @adapter.deliver(notification: notice, delivery: Delivery.new("delivery-fr"))
      end
    end

    message = ActionMailer::Base.deliveries.last
    assert_equal "Nouveau commentaire", message.subject
    assert_includes message.html_part.body.to_s, "Nouveau commentaire"
    assert_includes message.html_part.body.to_s, "Un message utile"
    assert_includes message.text_part.body.to_s, "Nouveau commentaire"
    assert_includes message.text_part.body.to_s, "Un message utile"
    refute_includes message.html_part.body.to_s, "English title"
    refute_includes message.text_part.body.to_s, "English body"
  ensure
    I18n.available_locales = previous_locales
    ActionMailer::Base.delivery_method = previous_delivery_method if previous_delivery_method
  end

  private

  def locale_notice(title, body)
    {
      recording_studio_notifications_email: {
        test: { notice: { title: title, body: body } }
      }
    }
  end

  def with_unsubscribe_helpers(&)
    RecordingStudioNotifications.stub(:list_unsubscribe_headers, {}) do
      RecordingStudioNotifications.stub(:unsubscribe_url, nil, &)
    end
  end

  def register_email_templates(key, individual_mailer: nil, rollup_mailer: nil)
    email = {}
    email[:individual_mailer] = individual_mailer if individual_mailer
    email[:rollup_mailer] = rollup_mailer if rollup_mailer

    RecordingStudioNotifications.register_notification_type(
      key,
      label_key: GENERIC_LABEL_KEY,
      **TYPE_COPY,
      available_channels: [:email],
      channel_options: { email: email }
    )
  end

  def with_absolute_open_link(&)
    with_local_open_routes do
      with_mailer_host(&)
    end
  end

  def with_local_open_routes(&)
    route_set = ActionDispatch::Routing::RouteSet.new
    route_set.draw do
      resources :notifications, only: [] do
        member { get :open }
      end
    end
    RecordingStudioNotifications::Engine.stub(:routes, route_helpers_for(route_set), &)
  end

  def route_helpers_for(route_set)
    helpers = Object.new
    helpers.define_singleton_method(:url_helpers) { route_set.url_helpers }
    helpers
  end

  def with_mailer_host(host: "mail.example", &)
    options = host.present? ? { host: host, protocol: "https" } : {}
    Rails.stub(:application, mailer_application(options), &)
  end

  def mailer_application(options)
    application = Object.new
    route_set = Object.new
    route_set.define_singleton_method(:default_url_options) { options }
    mailer_config = Object.new
    mailer_config.define_singleton_method(:default_url_options) { options }
    config = Object.new
    config.define_singleton_method(:action_mailer) { mailer_config }
    config.define_singleton_method(:root) { Pathname.new(Dir.pwd) }
    application.define_singleton_method(:routes) { route_set }
    application.define_singleton_method(:config) { config }
    generator = @reply_key
    application.define_singleton_method(:key_generator) { generator }
    application
  end

  def with_replyable(type, &)
    RecordingStudioNotifications.stub(:replyable?, ->(candidate) { candidate.to_sym == type }, &)
  end

  def build_notification(id: "notification-1", notification_type: :comment,
                         recipient: Recipient.new(email: "person@example.test"))
    Notification.new(id: id, notification_type: notification_type, title: "Comment", recipient: recipient)
  end
end
