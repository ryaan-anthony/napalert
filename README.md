# NapAlert

A shared baby sleep log for two parents. One tap says what happened; the app works out wake windows, daytime sleep, the next nap and bedtime, and charts how settling is going. Either phone can log, and both stay in step.

Rails 8, PostgreSQL and Hotwire, with Google sign-in for an allowlist of addresses and Web Push notifications. It keeps one baby's log.

## How it works

- **Entries** are the only thing stored: one row for each tap. `SleepLog` turns them into naps, nights and days every time, so an edited or backdated entry corrects everything after it.
- **A day runs from morning wake to morning wake.** A 2 AM waking belongs to the evening before.
- **`SleepPattern`** learns her usual windows and nap lengths from the last 14 days, once there are five days to go on. A window moves at most 30 minutes from its setting, and each is at least as long as the one before.
- **`DayPlan`** projects the rest of the day as a 2-nap and a 3-nap day. A short nap shortens the next window, and one long nap a day is protected.
- **Taps are kept on the phone until the server has them**, with the time they were made, so one made without signal isn't lost or saved twice.
- **Notifications:** `NapWindowJob` looks every minute and alerts once, 10 minutes before a window ends. `PartnerPushJob` tells the other parent when she falls asleep or wakes, by day unless they turn on nights too.
- **Colors** follow the local time of day (`app/javascript/sky.js`).

## Development

Needs Ruby 3.4.13 and PostgreSQL.

```bash
cp .env.example .env   # then fill it in
bin/setup              # installs, creates the database, starts the server
bin/rails db:seed      # five weeks of made-up nights (replaces the development log)
bundle exec rspec      # tests; line coverage must stay at 95% or more
bin/ci                 # everything CI checks
```

The Google OAuth client needs `http://localhost:3000/auth/google_oauth2/callback` as a redirect address.

## Deploy

Pushing to `main` runs CI, then `.github/workflows/deploy.yml` builds and starts the app on its server from a self-hosted runner. If the new version doesn't answer, the one before it is put back. Until `DEPLOY_HOST` is set, nothing is deployed.

### The server

1. A self-hosted GitHub Actions runner registered to this repository, on the same network as the server. It needs only an SSH client.
2. A VM with Docker and PostgreSQL 17, reachable over SSH from the runner. PostgreSQL has a user `napalert` that owns two empty databases: `napalert_production` and `napalert_production_queue`. The first start creates the tables.
3. A public HTTPS address that forwards to port 80 on the VM, such as a Cloudflare Tunnel. Phones allow notifications only over HTTPS. Keep port 80 closed to everything else: the app takes every request as having come over HTTPS.
4. A Google OAuth client with `https://<APP_HOST>/auth/google_oauth2/callback` as a redirect address.

### The `production` environment on GitHub

| Variable | Value |
|---|---|
| `APP_HOST` | The public host name, without `https://` |
| `DEPLOY_HOST` | The VM's host name |
| `CONTACT_EMAIL` | Optional: shown publicly on `/privacy` |
| `DEPLOY_USER` | Optional, `engineer` by default. Must be able to run `docker` |
| `DB_NETWORK` | Optional, `postgres_postgres_net` by default. The Docker network PostgreSQL is on |
| `PGHOST` | Optional, `postgres` by default |
| `DEPLOY_KNOWN_HOSTS` | Optional but better: the VM's checked `ssh-keyscan` lines. Without it, the key is trusted at each deploy |

| Secret | Value |
|---|---|
| `SSH_PRIVATE_KEY` | The deploy user's key |
| `SECRET_KEY_BASE` | `openssl rand -hex 64` |
| `DATABASE_PASSWORD` | The `napalert` user's password |
| `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET` | From the OAuth client |
| `ALLOWED_EMAILS` | Google addresses that may sign in, separated by commas. Removing one signs it out and stops its notifications |
| `VAPID_PUBLIC_KEY`, `VAPID_PRIVATE_KEY` | `bin/rails push:keys`. Changing them later turns notifications off on every device |
| `SENTRY_DSN` | Optional. Errors are sent without personal data or exception messages |

### Then, on each phone

1. Open the address and sign in.
2. Add it to the Home Screen. iPhones allow notifications only for an app opened from there.
3. Settings, Notifications, **Turn on**.

To bring a log over from the first version, export it there as JSON and import it under Settings, Data. Importing the same file twice adds nothing.

### Backups

Everything is in `napalert_production`; a regular `pg_dump` covers it. The queue database holds only pending jobs.
