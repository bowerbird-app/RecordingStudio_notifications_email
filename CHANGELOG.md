# Changelog

All notable changes to this project will be documented in this file.

## [Unreleased]

## [0.10.0] - 2026-12-31

### Changed

- Development and dummy apps pin FlatPack `~> 0.5` (`v0.5.42`),
  Recording Studio `~> 7.17` (`v7.17.0`), Accessible `~> 0.71` (`v0.71.0`),
  API `~> 1.34` (`v1.34.0`), Icons `~> 0.6` (`v0.6.0`), Logs `~> 0.10`
  (`v0.10.0`), Metrics `~> 0.12` (`v0.12.0`), Moveable `~> 6.2` (`v6.2.0`),
  Notifications `~> 0.33` (`v0.33.0`), and Trashable `~> 1.4` (`v1.4.0`).
  The dummy also pins Commentable `~> 0.13` (`v0.13.0`), Cache `~> 0.11`
  (`v0.11.0`), and Root Switchable `~> 0.23` (`v0.23.0`). These are
  development and test dependencies. Gemspec runtime ranges are unchanged:
  Recording Studio `>= 7.1`, `< 8.0` and Notifications `>= 0.25.0`, `< 1.0`.
- The dummy API config sets `root_type: Workspace` for API 1.26 and newer.
- The dummy `simplecov` pin loosens from the exact `1.0.2` to `~> 1.3` so
  the patched 1.3.3 line can resolve.
- The root Gemfile adds `puma` `~> 8.2`. Both lockfiles resolve Puma
  `8.2.1` and Debug `1.13.3`.
- `.ruby-version` and `test/dummy/.ruby-version` move to `3.3.14`.
- Security: lockfile-only dependency updates (action_text-trix 2.1.21,
  addressable 2.10.0, bootsnap 1.27.1, crass 1.0.10, debug 1.13.3,
  kamal 2.13.0, nokogiri 1.20.0, puma 8.2.1, rdoc 8.2.0, simplecov 1.3.3).

### Upgrade notes

- Bump this gem to `0.10.0`. No migration.
- Hosts that pin these companion gems should move to the tags above.
  Gemspec floors stay the same.
- Hosts on API `>= 1.26` set `config.root_type` (the dummy uses
  `Workspace`) and drop `api_management_authorization_required` if present.

## [0.9.0] - 2026-12-04

### Changed

- Requires `recording_studio_notifications` `>= 0.25.0`, `< 1.0`.
  Development and the dummy pin `~> 0.25` (`v0.25.0`).
- This gem adds no migration. The mail adapter, templates, and channel
  contract are unchanged. Copy is defined on `register` in Notifications.
- Development and dummy locks update `rack` to 3.2.9 and `websocket-driver`
  to 0.9.2. The dummy also moves `image_processing` to 2.2.2. Those pins
  clear current Bundler Audit advisories. This gem does not depend on
  `image_processing`.

### Upgrade notes

- Hosts on Notifications below `0.25.0` stay on this gem `0.8.0`.
- Bump this gem to `0.9.0` and Notifications to `>= 0.25.0`, `< 1.0`.
- There is no migration in either gem for this step.
- On each `register` call, set `title_key:`, `body_key:`, `trigger_key:`,
  and `params:`. `params` may be `[]`. `sample_params:` must include every
  declared name. Put the strings, including the trigger sentence, in a
  locale file.
- Delete `title_key:` and `body_key:` from every `notify`, `notify_each`,
  and `notify_fan_out` call. Pass only the declared params.
- Drain in-flight `NotifyJob` jobs and fan-out payloads that still carry
  `title_key` or `body_key` before you upgrade. A queued job that still
  includes those keys raises `ArgumentError`.
- Suppressions, List-Unsubscribe headers, `DeliveryToken`, reply signing,
  who is mailed, template escaping, English mail chrome, and `deliver_now`
  stay as they are.

## [0.8.0] - 2026-12-03

### Changed

- Requires `recording_studio_notifications` `>= 0.23.0`, `< 1.0`.
  Development and the dummy pin `~> 0.23` (`v0.23.0`).
- `ActionMailerAdapter#deliver` and `#deliver_rollup` render inside
  `RecordingStudioNotifications.with_recipient_locale`. The adapter still
  calls `deliver_now`.
- Mail chrome stays English. "View notification", "Unsubscribe", and the
  rollup subject "N notifications" do not follow the recipient locale.
  The notification title and body do.

### Upgrade notes

- Bump this gem to `0.8.0` and Notifications to `>= 0.23.0`, `< 1.0`.
- Run the Notifications 0.23 migration
  `20261203010000_replace_notification_text_with_translation_keys`.
  It deletes every notification, delivery, and reply. Preference rows stay.
  `down` is irreversible.
- Replace `register` `label:` and `description:` with `label_key:` and
  `description_key:`.
- Replace `notify`, `notify_each`, and `notify_fan_out` `title:` and
  `body:` with `title_key:`, `body_key:`, and `params:`.
- This gem adds no migration. Suppressions, reply signing, and
  List-Unsubscribe headers are unchanged.
- The dummy Tailwind file lists Recording Studio, Notifications, and
  Flatpack as absolute `@source` paths, so a checkout that is not at the
  filesystem root still builds Flatpack component classes. Rebuild with
  `bin/rails tailwindcss:build` from `test/dummy`.
- The dummy pins `puma` `>= 8.1.2` and `net-ssh` `>= 7.3.10`. Kamal stays
  on the net-ssh 7.3 line.

## [0.7.0] - 2026-11-19

### Changed

- Development and dummy apps pin Recording Studio `~> 7.8` (`v7.8.0`),
  FlatPack `~> 0.2` (`v0.2.0`), Accessible `~> 0.58` (`v0.58.0`),
  API `~> 1.21` (`v1.21.2`), Icons `~> 0.5` (`v0.5.0`), Logs `~> 0.9`
  (`v0.9.0`), Metrics `~> 0.10` (`v0.10.0`), Moveable `~> 6.1` (`v6.1.0`),
  Notifications `~> 0.21` (`v0.21.0`), and Trashable `~> 1.3` (`v1.3.0`).
  The dummy also pins Cache `~> 0.8` (`v0.8.0`) and Root Switchable
  `~> 0.17` (`v0.17.0`). Commentable stays `v0.12.0`.
- The dummy drops the `flat_pack/heroicons` importmap pin. FlatPack 0.2
  renders icons on the server.
- The dummy adds `config/recording_studio_api.yml`. API 1.12 and newer raise
  on boot when that file is missing.

### Upgrade notes

- Hosts MUST run the Recording Studio 7.4, 7.5, and 7.7 migrations if they
  have not.
- flat_pack 0.2.0 is supported; hosts moving to 0.2 must remove the manual
  `flat_pack/heroicons` importmap pin and any `flat-pack--icon` controller
  registration.
- Gemspec floors stay Recording Studio `>= 7.1`, `< 8.0` and Notifications
  `>= 0.20.0`, `< 1.0`. This gem adds no migration.

## [0.6.0] - 2026-11-19

### Added

- Reply-by-email for notification types where
  `RecordingStudioNotifications.replyable?` is true. The message Reply-To
  is `reply+<code>@config.reply_domain`. The code is lowercase base32, fits
  in a 64 character local part, and expires. The default expiry is 30 days
  (`config.reply_address_expires_in`).
- The reply signing key uses the purpose
  `recording_studio_notifications_email.reply_address`. The delivery
  reference token, its format, and `signed_reference_expires_in` are
  unchanged.
- Stable Message-ID values stay in place. When `notification.thread_key`
  is present, In-Reply-To and References name a hash of that key under
  `message_id_domain`. The raw key is not in the header.
- `RecordingStudioNotificationsEmail::ReplyMailbox` and
  `Services::ParseInboundReply`. The host enables Action Mailbox and routes
  `/^reply\+/` to the mailbox. This gem mounts no route. The gem still
  loads when Action Mailbox is not loaded.
- Inbound checks for HMAC, expiry, recipient address, a trusted DMARC
  pass, auto-replies, bounces, quoted text, and body and attachment
  limits. `config.inbound_authserv_ids` names the ingress authserv-ids.
  An empty list trusts no Authentication-Results field.
  Attachments are stored as Active Storage blobs. A blank body is
  rejected only when the reply has no attachments. Blobs stay stored
  only when `handle_reply` returns `ok`. Every other outcome, an
  unexpected handler error, and a partial upload failure purge the
  blobs already stored. The parser calls `handle_reply` with
  `channel: :email` and the inbound Message-ID.

### Changed

- Gemspec requires `recording_studio` `>= 7.1`, `< 8.0` and
  `recording_studio_notifications` `>= 0.20.0`, `< 1.0`.
- Development pins move to notifications `v0.20.0`. The root app pins
  Recording Studio `v7.3.0` so that dependency can install. The dummy
  already pinned Recording Studio `v7.3.0`.
- The dummy copies the Notifications inbox-index and inbound-reply
  migrations, and installs the Action Mailbox and Active Storage tables,
  so reply tests can run.

### Upgrade notes

- Bump to `0.6.0`. This gem adds no migration.
- Install Notifications `>= 0.20.0`, `< 1.0`. That release requires
  Recording Studio `>= 7.1`, `< 8.0`. Run
  `bin/rails generate recording_studio_notifications:migrations` and
  `bin/rails db:migrate` for the Notifications 0.20 reply tables.
- Hosts that accept replies also run the Action Mailbox and Active Storage
  install migrations. Set `config.reply_domain`, point MX at the ingress,
  and route `/^reply\+/` to
  `recording_studio_notifications_email/reply`. See the README.
- Leave `reply_domain` unset to keep the previous Reply-To behavior.
  Types without a reply handler also keep `config.reply_to`.
- Suppressed addresses still do not receive mail. Hard bounces, complaints,
  and unsubscribes still suppress. Soft bounces do not. List-Unsubscribe
  headers and unsubscribe links stay on every message.
- `DeliveryToken` is unchanged. Do not reuse its purpose or expiry for
  reply addresses.
- A rejected reply is ignored. This gem does not bounce it and does not
  send mail back. A duplicate is processed. A failed handler, or a
  result this gem does not recognize, raises `ReplyFailedError` with
  the reason symbol only. Action Mailbox marks that inbound email
  failed. `RoutingJob` does not retry it. Re-run it from the Rails
  Conductor inbound email page, or with `pending!` and `route` in a
  console, before Action Mailbox incinerates it. Notifications rolls
  the claim back, so the same Message-ID can be tried again.

## [0.5.4] - 2026-11-15

### Changed

- Gemspec requires `recording_studio` `>= 7.0`, `< 8.0` and
  `recording_studio_notifications` `>= 0.18.0`, `< 1.0`.
- Development and dummy apps pin Recording Studio `v7.0.0`, Notifications
  `v0.18.0`, Accessible `v0.44.0`, Trashable `v0.17.0`, and Metrics
  `v0.9.0`. The dummy also pins Root Switchable `v0.16.0`. Commentable stays
  `v0.8.0`, Cache stays `v0.6.3`, and FlatPack stays `v0.1.356`.
- Dummy roots are created with `RecordingStudio.create_root_recording!(recordable, actor:)`.
  Lookups stay on `root_recording_for`.
- Dummy `authorize_write` allows a write when an actor is present, including a
  new root where `root_recording` is nil. It does not set
  `allow_unauthorized_writes`.
- Dummy kept-recording lookups use `Recording.kept`. Trashable 0.16 removed
  `recording_studio_trashable_kept_sql`.
- The dummy copies core migration `add_root_recording_id_to_recording_studio_events`.
- Dummy lock updates `msgpack` to `1.8.7` and `puma` to `8.1.0` so
  bundler-audit is clean.

### Upgrade notes

- Bump to `0.5.4`. This gem adds no migration of its own. Recording Studio 7
  stores `root_recording_id` on events. Run core migration
  `add_root_recording_id_to_recording_studio_events` if that column is missing.
- Install Recording Studio `>= 7.0`, `< 8.0` and Notifications `>= 0.18.0`,
  `< 1.0`.
- `root_recording_for` only finds a root. Create one with
  `RecordingStudio.create_root_recording!(recordable, actor:)`. A second call
  returns the same root and does not append another event.
- Set `config.authorize_write` and pass an actor on writes. A new root is
  authorized with `root_recording` nil. Do not set `allow_unauthorized_writes`.
- Replace `recording_studio_trashable_kept_sql` with `Recording.kept` when
  moving to Trashable 0.17.

## [0.5.3] - 2026-11-15

### Changed

- Allow recording_studio < 8.0 (core 7 phase 1).

## [0.5.2] - 2026-11-04

### Changed

- Development pins: `flat_pack` v0.1.341, `recording_studio_metrics`
  v0.7.2, `recording_studio_trashable` v0.12.2, dummy `recording_studio_cache`
  v0.6.2, dummy `recording_studio_root_switchable` v0.11.4. Core stays
  v6.3.0, Accessible v0.24.0, notifications v0.14.7. `view_component`
  stays `4.20.0`.

### Upgrade notes

- No application change. There is no migration.

## [0.5.1] - 2026-11-02

This release also includes 0.4.1 through 0.5.0 below (first tagged release since v0.4.0).

### Changed

- The root CI workflow has a Security job. It runs Brakeman and
  `bundler-audit check --update` on this gem and on `test/dummy`.
  Checkout and Ruby setup are pinned by commit. The org token is set
  only on the steps that install gems.
- The dummy lock updates `addressable` to `2.9.2` so that audit is clean.

### Upgrade notes

- No application change. `view_component` stays `4.20.0`. There is no
  migration.

## 0.5.0 - 2026-11-02

### Removed

- The mailer registry, `NotificationTypeMailerRegistration` (and its
  prepend on the notifications type registry), and
  `RecordingStudioNotificationsEmail.notification_type_mailers`.
- The `Adapters::ActionMailerAdapter` and `Channels::ActionMailerAdapter`
  aliases.

### Breaking

- `tracked_notification_path` is the absolute
  `RecordingStudioNotifications.notification_url`.
- `deliver` raises `ArgumentError` when the mailer host is missing.
  Set `config.action_mailer.default_url_options[:host]` (the same options
  as unsubscribe links) before sending. Custom mailers that expected a
  relative path should use the absolute URL as the link and should not
  prefix another host. A missing open route still leaves the path off.

### Upgrade notes

- Register email template paths on the notification type:

```ruby
channel_options: {
  email: {
    individual_mailer: "notification_mailer/individual/page_comment",
    rollup_mailer: "notification_mailer/rollup/page_comment"
  }
}
```

  Read them with `definition.channel_options.dig(:email, :individual_mailer)`.
  `:email` has to be an available channel. Omitted paths still use this
  gem's bundled individual and rollup templates.
- Use `RecordingStudioNotificationsEmail::ActionMailerAdapter`. The
  `Adapters::` and `Channels::` aliases are gone.
- No migration. `view_component` stays `4.20.0`.

## 0.4.7 - 2026-11-02

### Changed

- Notifications is pinned to tag `v0.14.7`. The gemspec floor is
  `>= 0.14.7` and `< 1`.
- A replayed provider event asks `Delivery#email_event_applied?`.
  Timestamps stay on `Delivery#email_event_at`. This gem no longer keeps
  its own email timestamp keys.
- The open link in an individual email stays
  `open_notification_path` from notifications. It is left off when that
  helper is missing or the route cannot be built. Other errors still
  propagate. Absolute links are not part of this patch.
- `Event#url` uses `UrlSafety` for control characters and backslashes.
  The local character check is gone.
- The dummy inbox sets `config.default_inbox_scope` to `current_root`.
  There is no local inbox patch.
- Lock updates that came with the notifications pin: `nokogiri` `1.19.6`
  and `rails-html-sanitizer` `1.7.2`.

### Upgrade notes

- Move to notifications `0.14.7` or newer before this version.
  `tracked_notification_path` is still the notifications open path.
- Set notifications `config.default_inbox_scope` to `"current_root"` or
  `"all"`. Delete any inbox scope patch.
- No migration. `view_component` stays `4.20.0`.

## 0.4.6 - 2026-11-02

### Changed

- Runtime dependencies are Recording Studio `>= 6.1.0` and `< 7`, and
  notifications `>= 0.14.0` and `< 1`.
- Development pins are FlatPack `v0.1.332` and Root Switchable `v0.11.3`.
- Lock updates that came with those pins: `rack` `3.2.8`, `rack-test`
  `2.3.0`, `loofah` `2.25.3`, `nokogiri` `1.19.5`, and `io-console` `0.9.5`.

### Upgrade notes

- Hosts on notifications older than `0.14.0`, or on Recording Studio 7,
  need to move before this version.
- No migration. `view_component` stays `4.20.0`.

## 0.4.5 - 2026-11-02

### Changed

- The dummy signed-in screens use one layout. `recording_studio_layout`
  returns `flat_pack_sidebar`. Devise keeps the `application` layout.
- Dummy page forms use FlatPack selects. The workspace outline uses
  Recording Studio labels and only the current workspace.
- The dummy Tailwind build also scans FlatPack, core, and notifications
  when those gems are installed under `lib/ruby`.
- The dummy seed puts a folder and a page in Private Workspace, which is
  what the workspace outline shows for that root.
- The workspace outline lists pages and folders. The config sample marks
  `individual_mailer` and `rollup_mailer` as deprecated. `0.5.0` removes
  them in favor of notifications `0.14.3` `channel_options`.

### Upgrade notes

- Dummy only. Drop a copied `layout :application_layout` override and return
  `flat_pack_sidebar` from `recording_studio_layout` for signed-in screens.
- No migration.

## 0.4.4 - 2026-11-02

### Changed

- The dummy inbox uses notifications' current workspace. The class_eval
  override that forced every workspace is gone. Choosing "all workspaces"
  waits until notifications ships `config.default_inbox_scope`.
- The workspace switcher lists workspaces you can open, through Accessible.
  Creating a page requires access to change that workspace. Sending a notice
  requires admin on the current workspace, and it goes only to people who
  can open that workspace.
- The notice form uses `new_system_notifications_path`. The singular
  `new_system_notification_path` helper raised `NameError`.
- Page comment mail no longer hides errors from `notify`.

### Upgrade notes

- Dummy hosts that copied the inbox scope patch should delete it. The inbox
  stays on the current workspace until notifications adds
  `config.default_inbox_scope`. This gem will adopt that in a later release.
- No migration.

## 0.4.3 - 2026-11-02

### Changed

- Loading `config/recording_studio_notifications_email.yml` ignores a missing
  file. Invalid YAML, or a file that is not a hash, raises
  `ConfigurationError` instead of logging and continuing.
- The open-notification path in mail is omitted only when the notifications
  route helper is missing or cannot build the path. Other errors propagate.

### Upgrade notes

- Fix invalid `recording_studio_notifications_email.yml` before booting.
  A missing file is still fine; set `config.from` in the initializer.
- No migration.

## 0.4.2 - 2026-11-02

### Changed

- `Event#url` always asks `RecordingStudioNotifications::UrlSafety.safe?`.
  The local fallback that accepted any http(s) host is gone. Control
  characters and backslashes are still rejected before that check.
- Gem tests call `reset_configuration!`, notification-type registration, and
  public suppression checks. They no longer swap private configuration state
  or remove parent constants.
- The dummy app depends on `minitest-mock` so a test can stub one delivery
  for the length of a block.

### Upgrade notes

- Hosts already on notifications `0.10.0` or newer see the same URL check.
  Allow absolute links by setting notifications `allowed_url_hosts`.

## 0.4.1 - 2026-11-02

### Changed

- The dummy home page and install docs describe this email channel. Template
  leftovers are gone: the dumped install page, the unused Stimulus hello
  controller, the empty makeup-artist example, and the nested dummy GitHub
  workflow files.
- Dummy Tailwind no longer scans one hardcoded notifications checkout. The
  dummy test database no longer shares `DB_NAME` with development.
- The README lists the current GitHub tag pins. Copilot guidance matches the
  suppression migration and webhook action this gem already ships.

## [0.4.0] - 2026-10-29

### Changed

- Runtime dependency `recording_studio` is now `>= 6.1.0`. Development and dummy
  apps pin core tag `v6.3.0` and FlatPack tag `v0.1.329`.
- Companion dummy pins: notifications `v0.14.1`, Commentable `v0.7.0`,
  Accessible `v0.24.0`, Trashable `v0.12.0`, Metrics `v0.7.0`, Cache `v0.6.0`,
  and Root Switchable `v0.11.2`.
- Dummy chrome follows core 6 layout: `recording_studio_layout`, a String
  Root Switchable `config.layout`, and FlatPack Card `border:` / `shadow:`
  instead of `style:`.

### Upgrade notes

- Bump to `0.4.0`. Requires Recording Studio `>= 6.1.0`. Stay on `0.3.15` if
  you are still on Recording Studio 4.
- Pin notifications to a 6.1-capable release (`v0.14.1` in this dummy).
- No migration for this gem. See [Upgrading](docs/UPGRADING.md).

## [0.3.15] - 2026-10-17

### Changed

- Pin `recording_studio_notifications` to `v0.10.0`. The runtime dependency is
  now `>= 0.10.0, < 1`. Metrics stays `>= 0.3, < 0.4`; 0.10.0 does not
  require another pin bump.
- Opened, clicked, bounced, complained, and unsubscribed callbacks call
  `Delivery#mark_email_*!(at:)`. A repeated event is already applied when the
  delivery predicate is true, or when that method's metadata timestamp is
  already set. Those events no longer raise `UnsupportedWebhookEventError`.
- Hard bounces, complaints, and unsubscribes still write the address
  suppression in their own transaction first. Soft, missing, and unknown
  bounce types still update the delivery and do not suppress.
- Individual and rollup mail includes `List-Unsubscribe` and
  `List-Unsubscribe-Post` from `RecordingStudioNotifications.list_unsubscribe_headers`,
  and an unsubscribe link from `RecordingStudioNotifications.unsubscribe_url`,
  in the HTML and text templates.

### Upgrade notes

- Bump notifications to `v0.10.0` and run
  `bin/rails generate recording_studio_notifications:migrations` then
  `bin/rails db:migrate`. That migration adds `inbox`.
- Set `default_url_options` so the unsubscribe link is absolute.
- See [Upgrading](docs/UPGRADING.md).

## [0.3.14] - 2026-10-16

### Added

- `recording_studio_notifications_email_suppressions` stores one normalised
  address, a bounce, complaint, or unsubscribe reason, the provider, and `lifted_at`.
  `Suppression.suppress!`, `suppressed?`, and `lift!` are the public API.
- `bin/rails generate recording_studio_notifications_email:migrations` copies
  that migration into the host. The dummy app includes it.
- `Webhooks::ApplyEvent.register!(provider:)` registers a
  `recording_studio_webhooks` action that calls `process_webhook_event!`.
- Both adapter paths raise `SuppressedRecipientError` before `deliver_now`
  when the resolved address is suppressed.
- CI runs the dummy app tests against PostgreSQL and fails when merged line
  coverage is below 94%.

### Changed

- Rollup delivery updates (`mark_delivered!` and the webhook loop) run in one
  transaction.
- Hard bounces, complaints, and unsubscribes write the suppression in their
  own transaction first, then update deliveries. The address comes from the
  delivery's recipient. Only explicit hard or permanent bounce values
  suppress. A missing, blank, or unrecognised type, including SES
  `Undetermined`, is soft: the delivery is updated, no suppression is
  written, and no error is raised. `bounce_type` is normalised from the
  payload.
- Development pins: notifications `v0.9.0`, metrics `v0.3.1`
  (`>= 0.3`, `< 0.4`), root_switchable `v0.9.4`, and trashable `v0.11.1`
  so the metrics floor resolves.
- `individual_mailer` and `rollup_mailer` stay on this gem's registration
  wrapper. Notifications 0.9 rejects unknown register options, so a catch-all
  `**options` is no longer treated as support for those paths.
- Webhook callbacks call only `mark_delivered!(at:)` and `mark_email_*!(at:)`.
  Missing canonical methods raise `UnsupportedWebhookEventError`.
- `WebhookEvent` no longer builds an idempotency key. Inbound dedupe stays in
  `recording_studio_webhooks`.

### Removed

- Legacy delivery aliases, including `failed?` / `mark_failed!` and the
  opened-to-`read_at` fallback.
- The undocumented `webhook_event_transformer` configuration, which had no
  implementation.
- Committed `coverage/` directories. They are gitignored.

### Upgrade notes

- Run `bin/rails generate recording_studio_notifications_email:migrations`
  and `bin/rails db:migrate`.
- Register `Webhooks::ApplyEvent` with `recording_studio_webhooks` from the
  host. Do not add an inbound-event table, signature verifier, or route in
  this gem.
- Opened, clicked, bounced, complained, and unsubscribed callbacks require
  `recording_studio_notifications` 0.10.0 `mark_email_*!` methods. Until then
  they raise `UnsupportedWebhookEventError`. Explicit hard bounces,
  complaints, and unsubscribes still suppress the address. Map the provider
  bounce field onto `bounce_type` as described in the README. A missing,
  blank, or unknown type is a soft bounce and does not suppress.
- Pin notifications `v0.9.0`, metrics `>= 0.3, < 0.4` (tag `v0.3.1`), and
  root_switchable `v0.9.4`. Trashable moves to `v0.11.1` because `v0.11.0`
  still requires metrics `~> 0.2`. No new migration for those gems.
- See [Upgrading](docs/UPGRADING.md).

## [0.3.1] - 2026-09-02

Cloud Agent Builds now boot like Billing 0.9.13. Email-as-notice behavior is
unchanged.

### Added

- Tracked Cloud Agent boot files: `.cursor/environment.json` runs
  `.cursor/install.sh`. `.cursor/start.sh` starts PostgreSQL on each boot.
- `.cursor/install.sh` provisions a cold image. On a warm snapshot it skips
  apt, ruby-build, db:prepare, and tailwind when Ruby, bundle, and Postgres
  are already usable. A skippable provision failure does not fail the Build.
  Fetch-skills always runs last, not `|| true`.
- `.cursor/fetch-skills.sh` loads the skill pack into gitignored
  `.cursor/skills/` and `.cursor/rules/`. Those directories are not vendored
  and are not packaged in the gem.

### Upgrade notes

- No host or schema changes. Rebuild the Cloud Agent environment with Draft
  off so Build loads the pack. See [Upgrading](docs/UPGRADING.md).

## [0.3.0] - 2026-09-01

### Changed

- `Event` uses `delivery_payload_for` when a delivery is present.
- Require `recording_studio_notifications` `>= 0.3.0`.

### Upgrade notes

- Install `recording_studio_notifications` `0.3.0` first.

## [0.2.0] - 2026-09-01

### Changed

- Require RecordingStudio `~> 4.2` (tested against `4.2.0`).
- Development and dummy pins: RecordingStudio `v4.2.0`, RecordingStudioAccessible
  `v0.7.0`, RecordingStudioRootSwitchable `v0.5.0`, RecordingStudioCommentable
  `v0.3.0`.
- Unit tests load `minitest/mock` and pass hash sources into `Event.new`.

### Upgrade notes

- Upgrade RecordingStudio to `4.2.0` or newer before installing this gem
  version. Hosts still on RecordingStudio 3.x must upgrade core first.
- Run the RecordingStudio harden migration if you have not already
  (`rails g recording_studio:migrations` then `rails db:migrate`).
- Companion dummy pins should move with core: Accessible `0.7.0+`, Root
  Switchable `0.5.0+`, and Commentable `0.3.0+` when those addons are used.
- No migration is required for this email channel gem itself.

## [0.1.0] - 2026-07-16

### Added

- Standalone `RecordingStudioNotificationsEmail` Rails engine.
- Thread-safe template and recipient resolver registries.
- Action Mailer channel registration with individual and rollup delivery.
- HTML and text fallback templates.
- Expiring signed correlation references.
- Recording Studio-backed normalized event facade.

[Unreleased]: https://github.com/bowerbird-app/RecordingStudio_notifications_email/compare/v0.9.0...HEAD
[0.9.0]: https://github.com/bowerbird-app/RecordingStudio_notifications_email/compare/v0.8.0...v0.9.0
[0.8.0]: https://github.com/bowerbird-app/RecordingStudio_notifications_email/compare/v0.7.0...v0.8.0
[0.7.0]: https://github.com/bowerbird-app/RecordingStudio_notifications_email/compare/v0.6.0...v0.7.0
[0.6.0]: https://github.com/bowerbird-app/RecordingStudio_notifications_email/compare/v0.5.4...v0.6.0
[0.5.2]: https://github.com/bowerbird-app/RecordingStudio_notifications_email/compare/v0.5.1...v0.5.2
[0.5.1]: https://github.com/bowerbird-app/RecordingStudio_notifications_email/compare/v0.4.0...v0.5.1
[0.4.0]: https://github.com/bowerbird-app/RecordingStudio_notifications_email/compare/v0.3.15...v0.4.0
[0.3.15]: https://github.com/bowerbird-app/RecordingStudio_notifications_email/compare/v0.3.14...v0.3.15
[0.3.14]: https://github.com/bowerbird-app/RecordingStudio_notifications_email/compare/v0.3.1...v0.3.14
[0.3.1]: https://github.com/bowerbird-app/RecordingStudio_notifications_email/releases/tag/v0.3.1
[0.3.0]: https://github.com/bowerbird-app/RecordingStudio_notifications_email/releases/tag/v0.3.0
[0.2.0]: https://github.com/bowerbird-app/RecordingStudio_notifications_email/releases/tag/v0.2.0
[0.1.0]: https://github.com/bowerbird-app/RecordingStudio_notifications_email/releases/tag/v0.1.0
