# Cluster Headache Tracker

## What is Cluster Headache Tracker?

Cluster Headache Tracker is a privacy-focused Rails app for people with cluster headaches to log attacks, spot patterns, share reports, and use the app from the web, PWA, and native mobile shells. The product deliberately avoids email-based identity in favor of username/password accounts and keeps the core flows fast enough to use during an attack.

`CLAUDE.md` is only a compatibility shim that points here. Please read the separate file `STYLE.md` for coding style guidance.

## Development Commands

### Setup and Server
```bash
bin/setup                  # Install gems, prepare the DB, clear tmp/logs, then start bin/dev
bin/setup --skip-server    # Same setup flow without launching the dev server
bin/setup-git-hooks        # Configure .githooks/pre-push to run bundle exec bin/ci
bin/dev                    # Start the Rails server plus frontend watchers
```

Development URL: http://localhost:3000

If you want a local seeded account, set `SEED_USER_USERNAME` and `SEED_USER_PASSWORD` before running `bin/rails db:seed`.

### Testing
```bash
bin/rails test                              # Fast unit/controller/model tests
bin/rails test test/models/user_test.rb    # Single test file
bin/rails test:system                      # Capybara + headless Chrome
bin/ci                                     # Full local CI pipeline
```

CI pipeline (`bin/ci`) runs:
1. Setup (`bin/setup --skip-server`)
2. `bundle check`
3. Rubocop
4. Bundler audit
5. Importmap audit
6. Brakeman
7. Flay
8. Pending-migration check
9. Rails tests
10. System tests

### Database
```bash
bin/rails db:prepare       # Create/migrate local DBs
bin/rails db:setup_roles   # Provision the local PostgreSQL role and databases
bin/rails db:migrate       # Run migrations
bin/rails db:reset         # Drop, create, migrate, seed
bin/rails db:seed          # Seed the optional local user
```

### Release and Deploy
```bash
script/release 1.0.11      # Create and push an annotated v1.0.11 tag from origin/main
bundle exec kamal deploy   # Manual deploy
```

Production deploys are tag-driven. Pushing to `main` runs CI, but production release happens from `v*` tags through GitHub Actions.

Each release's notes are written by hand and committed as `packaging/release-notes/vX.Y.Z.md` before tagging: a plain-language summary, then New and Fixed items led by what changed for people, Thanks, and a full changelog link. `script/release` refuses to tag without the file, and `release.yml` stops before deploying when it's missing, then publishes it as the GitHub release's description.

### Migrations

- Always create migrations with Rails generators so timestamps, naming, and boilerplate stay consistent.
- Treat `db/schema.rb` as generated state, not a hand-edited file.

## Architecture Overview

### User Model and Authentication

This app is user-scoped and intentionally simple:

- `User` authenticates with Devise using username/password.
- Nothing in an account may say who the person is, since it holds health data. Usernames can't be email addresses (`User::PrivateUsername`), and are encrypted deterministically, so look one up by its exact value and search in Ruby. People with one from before are asked for another when they open a page (`PrivateUsernameRequired`, at `/choose-username`), never during an attack; `bin/rails usernames:count` says how many are left. `bin/rails usernames:notify` writes to them, and `ReplaceIdentifyingUsernamesJob` gives those who haven't changed it 30 days later a made-up one (`User::MadeUpUsername`, a keyed digest of the address, so signing in with the address still finds the account). Never add an email field.
- A forgotten password is replaced with a recovery code (`User::RecoveryCode`), shown once at `/recovery-code` and stored as a hash; `/forgot-password` takes it.
- `email_required?` is disabled, so email is not part of the product model.
- Admin access is currently a simple username check: `current_user.admin?` is true only for `username == "carmine"`.
- Custom Devise controllers redirect native-app logins back into the Hotwire Native flow.

### Core Domain Models

**User**
- Owns `headache_logs`, `share_tokens`, and one `feedback_survey`
- Sends an admin notification after signup
- Tracks changelog and welcome-modal acknowledgement state

**HeadacheLog**
- Central tracking entity with start/end times, intensity, side of the head, medication, triggers, and notes
- `intensity` is the worst pain. While an attack goes on, every change is a `PainReading`, which `HeadacheLog::PainCurve` draws
- Supports filtering, chart aggregation, CSV export, and CSV import
- Broadcasts create/update/destroy changes through Turbo Streams so the dashboard, charts, and ongoing-attack UI stay live

**Shadow**
- Mild pain that never became an attack, noted with one tap on the "+" page
- A record of its own so it can't end up in anything about attacks: averages, charts, cycles, days without attacks, widgets

**ShareToken**
- Generates time-limited public sharing links for a user's logs
- Tokens expire after 30 days
- Paused while the owner hasn't consented to health data processing

**FeedbackSurvey**
- One survey per user
- Stores product feedback, platform usage, doctor-sharing data, and feature preferences

### Request Flow and UI

- `HeadacheLogsController` is the main signed-in CRUD surface.
- `ChartsController` renders `HeadacheLog.charts` (`HeadacheLog::Charts`) over the same filtered dataset; the doctor's shared page, the print view and the public sample report draw the same charts.
- `SharedLogsController` exposes a token-based read-only view into a user's logs and charts.
- `FeedbackController` prevents duplicate survey submission and emails admins when new feedback arrives.
- `Admin::UsersController` and `Admin::FeedbackSurveysController` handle operational/admin tasks.

### Frontend Stack

- Rails 8.1 with Turbo, Stimulus, importmap, and Tailwind CSS 4
- DaisyUI for component styling
- Charts are HTML and SVG drawn on the server (`app/views/charts`, `ChartsHelper`), without a chart library
- PWA assets live under `app/views/pwa`
- Light or dark follows the device until someone picks one in Account (`users.appearance`). In CSS and classes, use Tailwind's `dark` variant, never `prefers-color-scheme`: it covers both
- Native app behavior is detected via user agent helpers and version parsing in `ApplicationHelper`

### Native Apps

The iOS ([crmne/cluster-headache-tracker-ios](https://github.com/crmne/cluster-headache-tracker-ios)) and Android ([crmne/cluster-headache-tracker-android](https://github.com/crmne/cluster-headache-tracker-android)) apps are Hotwire Native shells around these pages. What they rely on is a contract: change a bridge component's name, events or payload keys, a path in `public/configurations/*_v2.json`, or the user agent on both sides together, and keep the apps' bundled path configurations identical to the server's.

Installed apps pick up `public/configurations/*` at their next launch, so a change there reaches versions nobody can update. Read it against the last released app, not only the app's `main`: in Android 2.1.1, `hotwire://fragment/web/modal` is a bottom sheet that crashes on the first toolbar button or confirm sent over the bridge, so `android_v2.json` opens modals with `hotwire://fragment/web`. These files are served with `no-cache`. Apps only fetch them when their process starts and can hold an older copy, so forms also leave those controls out for Android 2.0 and 2.1 (`BridgeHelper#native_form_controls?`).

- User agent: `ClusterHeadacheTracker; platform=ios|android; version=X.Y.Z; build=N;`, plus `store=play` from Android builds Google Play installed. `ios_native_app?`, `android_native_app?`, `native_app_version`, `native_app_store`.
- Store builds (every iOS build, and Android with `store=play`) update through their store: `mobile_app_from_store?` keeps them from hearing about GitHub releases (Google Play forbids pointing at other downloads) and sends required updates to `AppConstants::IOS_APP_STORE_URL` or `PLAY_STORE_URL`. Only GitHub APK installs are offered the APK.
- `widget-status`: signed-in pages send `connect` with `{ ongoing, startedAt, lastAttackAt, attackFreeDays, attacksToday, locale }`; signed-out pages send `clear`, so widgets, shortcuts and the Live Activity forget the last account after signing out elsewhere, an expired session or a deleted account.
- Account deletion is in Settings for the apps too (`Users::AccountsController`, password required, native destructive alert), as both stores require; `/delete-account` explains it publicly for Google Play's deletion URL.
- Store review uses a synthetic account: `bin/kamal app exec -i --reuse "bin/rails demo:reset"` (asks for the password; or set `DEMO_PASSWORD`) (`DemoAccount`, username `appreview` by default) replaces its history with a made-up cluster period ending today. It refuses any account holding logs it didn't write. Reset it before each submission; reviewers may delete it.

### Sharing, Import, and Export

- CSV export is handled by `HeadacheLog.to_csv` and `HeadacheLogExportsController`
- CSV import is handled by `HeadacheLog.import_csv` and `HeadacheLogImportsController`. It detects Migraine Buddy exports (`HeadacheLog::MigraineBuddyExport`), skips attacks already logged at the same start time, and returns a `HeadacheLog::ImportResult` with the detected format and imported/skipped counts
- Share links are modeled as a separate resource (`resource :share_link`) instead of custom actions on logs

### Background Work and Notifications

- `AdminNotificationsMailer` sends new-user and new-feedback notifications
- `SitemapRefreshJob` regenerates the sitemap
- Reminders (`Reminder`, `User::Reminding`) are off until someone picks a time in Account, and go to the browsers they allowed (`PushSubscription`) through `DeliverRemindersJob`, every 10 minutes, at the person's own hour. They're skipped when there's nothing to remind of, and what shows on the locked phone never mentions headaches, attacks or medications. Only the browsers' own push services are written to; the privacy policy names them. The keys that sign them are `web_push` (`public_key`, `private_key`) in the credentials: without them, as in development, Account doesn't offer reminders. The apps don't show them yet.
- The app includes the Solid Queue / Solid Cache / Solid Cable stack from modern Rails defaults

### Security and Privacy

- Authentication is required for all personal data flows
- Shared links are token-based and expire
- `rack-attack` is enabled
- Data is scoped per user, with no multi-account tenancy layer
- What people log is encrypted at rest with Active Record encryption, non-deterministically (`ContentEncryption::RECORDS`: logs' medication, triggers, notes and side, medications' name and schedule note, feedback's free-text answers). The keys are `active_record_encryption` in the credentials (and the "Active Record Encryption" item in the 1Password vault); tests set their own in `config/environments/test.rb`. Never filter, sort or search those columns in SQL: narrow by plaintext columns, then match in Ruby (`HeadacheLog.matching`, `Medication.alphabetically`, `by_recent_use`). Usernames are the exception, encrypted deterministically. Until `encryption:verify` passes for them in production, `support_unencrypted_data` is on for that column only, with `extend_queries`. Medications are looked up and kept unique by `name_digest`, a keyed digest of the lowercased name (`Medication.named`). A new column holding health details gets `encrypts` and a line in `ContentEncryption::RECORDS`, and a form field that sends it under another name goes into `filter_parameters`; `bin/rails encryption:encrypt` encrypts rows stored before (resumable) and `encryption:verify` counts what's left. Every production row is encrypted, so `support_unencrypted_data` is off: plain text in those columns raises. Turn it on only for the length of a rollout that adds a column, until `encryption:verify` passes in production.
- Health data is processed only with explicit consent (GDPR Art. 9(2)(a), `User::HealthDataConsent`): a required, unticked checkbox at sign-up stores `users.consented_at`. Accounts without it are sent to `/consent` (`HealthDataConsentRequired`) before any signed-in page, except Settings, account deletion, the exports and public pages (`allow_without_health_data_consent`); other requests get 403. Their share links are paused (`ShareToken#paused?`): they show a short note saying the owner needs to open the app, never the logs or the PDF, and work again once the owner consents, until they expire. In the apps, consenting redirects to `/recede_historical_location` to rebuild the tabs, like signing in. `DemoAccount` consents for the review account.
- `bin/kamal console` in production goes through console1984: it asks who you are and why, records what's typed for a year, and shows encrypted columns as ciphertext until `decrypt!` and a reason. `bin/rails runner` isn't covered, so use the console for looking at people's data.
- Production errors go to our self-hosted Bugsink at https://errors.plenty.is (Hetzner, Germany), project `cluster-headache-tracker-production`, through the Sentry SDK (`config/initializers/sentry.rb`). The DSN is `sentry_dsn` in Rails credentials (`SENTRY_DSN` overrides it). Reports are full: exception messages, the request's URL, query, body, and headers, breadcrumbs, the user's id, and `client` and `locale` tags (`ApplicationController#set_error_report_context`). They leave out whatever `filter_parameters` names (passwords, tokens, keys, and the encrypted columns: notes, triggers, medications), the Authorization and Cookie headers, cookies, and IP addresses, and send no traces. Never set `send_default_pii`. The privacy policy says reports can hold health data from the request that failed; change it with them.

### Help chat

- The "?" (`HelpChatHelper#help_link`) opens our own Chatwoot (support.plenty.is) in a window: in the bar on the web, in Account in the apps, and in the footer for people who can't sign in. `HelpChat` is only available in production, with `chatwoot.website_token` and `chatwoot.hmac_token` in the credentials; elsewhere the link opens the questions page.
- Chatwoot knows a person by `User#support_identifier`, a keyed digest of their account's number, never by username. `User.find_by_support_identifier` finds the account in the production console when somebody asks for something about theirs. Send it nothing else but the app, version and language.
- A bot answers first ("Cluster Headache Tracker help" in Chat with Work, the inbox's Agent Bot) and hands over to Carmine. What people write goes to Chat with Work and its AI providers in the EU, as the privacy policy says: change it with them. The bot has no access to accounts, logs or other conversations; keep it that way. The inbox, and the setting that lets the bot answer before a conversation is assigned, are in crmne/terraform (`roles/chatwoot`).
- Its script runs in pages with health data, so browsers only run the file pinned in `HelpChat::SCRIPT_INTEGRITY`. An upgraded Chatwoot serves a new one: "?" then falls back to the questions page and `CheckHelpChatScriptJob` reports `HelpChat::ScriptChanged` to Bugsink. Check that the new file is Chatwoot's own, then change the pin and `test/fixtures/files/chatwoot/sdk.js` together: `curl -fsS https://support.plenty.is/packs/js/sdk.js | openssl dgst -sha384 -binary | openssl base64 -A`.

### Primary Keys

- Default Rails integer / bigint primary keys

## Testing Reference

- Standard Rails Minitest suite with `fixtures :all`
- `ActiveSupport::TestCase` includes Devise and Warden helpers in `test/test_helper.rb`
- System tests use Selenium with headless Chrome via `ApplicationSystemTestCase`
- System tests assert client-side JavaScript error tracking stays clean after each test
- Current coverage centers on headache logs, charts, shared logs, feedback, mailers, and the core user model

<!-- github-automation: pull-requests -->
## Pull requests

This section is maintained account-wide by
[crmne/github-automation](https://github.com/crmne/github-automation) and is
replaced when that policy changes. Do not edit it here. If it does not fit this
repository, say so in a review or issue, and put repository-specific rules in a
separate section, which takes precedence.

Review evidence stays out of the repository. Before-and-after screenshots,
captures, comparison pages, recordings, and anything else made to show
reviewers a change go in the pull request description or its comments: attach
the files there, or link a page published elsewhere. Only media the project
itself uses, such as documentation figures, release-note images, and app
assets, belongs in the repository.

Dependencies come from their package registry, such as crates.io, RubyGems, or
npm, or from repositories the maintainer controls, under `github.com/crmne/`
or this repository's own organization. A git dependency, or a patch, override,
or replace entry, may point only at such a repository, and adding or changing
one needs the maintainer's explicit approval. Never point a dependency at a
contributor's fork or any other source the maintainer does not control. When a
dependency needs a fix, send it upstream and ask the maintainer to carry it in
a fork they control until a release includes it.

Reviewers treat either problem in a pull request as a blocker.
<!-- /github-automation: pull-requests -->
