# frozen_string_literal: true

require "test_helper"
require "recording_studio_notifications/test_helpers"

class NotificationTypesContractTest < ActiveSupport::TestCase
  include RecordingStudioNotifications::TestHelpers

  test "registered types resolve their English copy" do
    assert_notification_types_valid(locales: [:en])
  end

  test "a system notice uses the title and body the admin typed" do
    user = User.create!(
      email: "system-notice-copy@example.com",
      password: "Password123!",
      password_confirmation: "Password123!"
    )

    notification = RecordingStudioNotifications.notify(
      notification_type: :system_announcement,
      recipient: user,
      actor: user,
      params: { text: "Maintenance tonight", body: "Back at 10." },
      channels: [:in_app],
      idempotency_key: "system-notice-copy/#{SecureRandom.uuid}"
    )

    assert_equal "Maintenance tonight", notification.title
    assert_equal "Back at 10.", notification.body
  end
end
