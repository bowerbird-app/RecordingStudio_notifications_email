# frozen_string_literal: true

register_dummy_notification_types = lambda do
  RecordingStudioNotifications.configure do |config|
    config.rollup_delivery_enabled = true

    # Register notification types used by the dummy app.
    config.notification_types.register(
      :generic,
      label_key: "dummy.notifications.types.generic.label",
      description_key: "dummy.notifications.types.generic.description",
      title_key: "dummy.notifications.generic.title",
      body_key: "dummy.notifications.generic.body",
      trigger_key: "dummy.notifications.generic.trigger",
      params: [],
      sample_params: {},
      icon: :bell,
      default_channels: [:in_app, :email],
      available_channels: [:in_app, :email],
      scope: :optional_root,
      allowed_cadences: %i[individual daily weekly],
      default_cadence: :daily
    )

    config.notification_types.register(
      :page_created,
      label_key: "dummy.notifications.types.page_created.label",
      description_key: "dummy.notifications.types.page_created.description",
      title_key: "dummy.notifications.page_created.title",
      body_key: "dummy.notifications.page_created.body",
      trigger_key: "dummy.notifications.page_created.trigger",
      params: %i[workspace page],
      sample_params: { workspace: "Studio Workspace", page: "Getting Started" },
      icon: :document_text,
      default_channels: [:in_app, :email],
      available_channels: [:in_app, :email],
      scope: :root,
      allowed_cadences: %i[individual daily weekly],
      default_cadence: :daily
    )

    config.notification_types.register(
      :page_comment,
      label_key: "dummy.notifications.types.page_comment.label",
      description_key: "dummy.notifications.types.page_comment.description",
      title_key: "dummy.notifications.page_comment.title",
      body_key: "dummy.notifications.page_comment.body",
      trigger_key: "dummy.notifications.page_comment.trigger",
      params: %i[page comment],
      sample_params: { page: "Getting Started", comment: "Can we add a screenshot here?" },
      icon: :chat_bubble_left_right,
      default_channels: [:in_app, :email],
      available_channels: [:in_app, :email],
      scope: :root,
      allowed_cadences: %i[individual daily weekly],
      default_cadence: :daily,
      channel_options: {
        email: {
          individual_mailer: "recording_studio_notifications_email/notification_mailer/page_comment",
          rollup_mailer: "recording_studio_notifications_email/notification_mailer/rollup/page_comment"
        }
      }
    )

    config.notification_types.register(
      :system_announcement,
      label_key: "dummy.notifications.types.system_announcement.label",
      description_key: "dummy.notifications.types.system_announcement.description",
      title_key: "dummy.notifications.literal.title",
      body_key: "dummy.notifications.literal.body",
      trigger_key: "dummy.notifications.types.system_announcement.trigger",
      params: %i[text body],
      sample_params: {
        text: "Maintenance tonight",
        body: "The app will be offline for an hour from 10 PM UTC."
      },
      icon: :megaphone,
      default_channels: [:in_app, :email],
      available_channels: [:in_app, :email],
      scope: :global,
      allowed_cadences: %i[individual daily weekly],
      default_cadence: :daily
    )
  end
end

RecordingStudioNotifications.configure do |config|
  config.deliver_later = false if Rails.env.development?
  config.default_inbox_scope = "current_root"

  # Resolve the current actor for API calls and engine controllers.
  config.actor_resolver = -> { Current.actor }

  register_dummy_notification_types.call
end

Rails.application.config.to_prepare do
  register_dummy_notification_types.call

  ActiveSupport::Notifications.unsubscribe("recordings.event_created")

  ActiveSupport::Notifications.subscribe("recordings.event_created") do |_name, _start, _finish, _id, payload|
    Notifications::PageCreatedNotifier.call(payload)
    Notifications::PageCommentNotifier.call(payload)
  end
end
