# Eastwoods Helpdesk

This repository powers the Eastwoods staff helpdesk. It is a self-hosted fork of Chatwoot. Develop and test locally with Docker. Coolify is the deployment target for the web and worker services. `CLAUDE.md` links to this guide.

## Behavior to preserve

- **Branding and navigation.** Use the Eastwoods Helpdesk name and icon on user-facing screens. Use the installation name in translated copy through `useBranding().replaceInstallationName`. Preserve upstream identifiers used by APIs, integrations, and stored data. Keep Enterprise links hidden by default with `HIDE_ENTERPRISE_LINKS`. Show the release version on the Super Admin installation card.
- **Teams.** Display team names with the casing staff entered in settings, selectors, and reports. Use the team ID for lookups and associations.
- **Agent access.** Microsoft Entra sign-in uses the Eastwoods directory. Keep Microsoft-only agent sign-in toggleable in **Super Admin → Settings → Agent sign-in**. Preserve separate Super Admin access so an administrator can recover the installation if agent SSO fails. See the [Entra setup and recovery guide](docs/microsoft-entra-sign-in.md).
- **Support email.** Connect the shared Outlook inbox using a staff delegate. The mailbox address identifies the inbox. The delegate authorizes access. Agent sign-in and Outlook have separate credentials and callback paths. Verify inbound mail and outbound replies independently when changing this integration. Outlook replies use Microsoft SMTP by default. The existing relay needs outbound SMTP configured on the inbox even when Coolify already has the global SMTP settings.

## Working locally

- Use a feature branch from `develop` and reuse its worktree for follow-up changes. Give concurrent local stacks separate ports, databases, and Redis instances or DB numbers. Keep local environment files and credentials out of Git.
- Use the Compose file and environment configured for the worktree when starting services or reading logs. The checked-in [development stack](docker-compose.yaml) names the web service `rails` and the worker `sidekiq`. See [.env.example](.env.example) for configuration keys. On a configured stack, use `docker compose ps` to check service status and `docker compose logs rails sidekiq` to inspect delivery or polling errors. Pass the same `-f` option for each command if the stack uses a custom Compose file.
- For host-side Ruby commands, use the version in [.ruby-version](.ruby-version), initialize rbenv with `eval "$(rbenv init -)"`, and run Rails tools with `bundle exec`. Use the pnpm version specified in [package.json](package.json).

## Making and checking changes

- Scope queries for inboxes, teams, and conversations to the current helpdesk account. Use existing model associations, ActiveRecord queries, and Sidekiq jobs. Generate schema changes with `bundle exec rails g migration <Name>`.
- For dashboard changes, reuse Vue components, Tailwind utilities, and English i18n source strings. Keep Eastwoods functionality available in the community build. Check shared callers when changing upstream code.
- Run focused Ruby specs with `bundle exec rspec <spec path>` and lint changed Ruby files with `bundle exec rubocop <files>`. For dashboard changes, run `pnpm test <test path>` and `pnpm exec eslint <files>`. Use a dedicated test database and fixture accounts for integration tests.
- When a test fails or an existing expectation changes, follow the `review-failing-tests` skill in the local Codex skills directory.
- For sign-in and mailbox changes, exercise the affected flow in a browser. The repository has fixtures for [Entra sign-in](tests/playwright/microsoft-entra/) and [Outlook shared mailboxes](tests/playwright/microsoft-outlook/). For documentation changes, verify the links, commands, and diff.

## Pull requests and Coolify

- Open PRs against `develop` in `EPCST/Helpdesk-Chatwoot`. A related issue or Linear ticket is optional. Describe the effect on agents or administrators, how to verify it, and any deployment action the change requires.
- Configure the Coolify Git application for branch `develop`, build pack **Docker Compose**, base directory `/`, and Compose location `/docker-compose.coolify.yaml`. Save and reload the Compose definition. Coolify routes the generated domain to the `eastwoods-helpdesk-rails` service on internal port `3000`. For a custom domain, assign it to that service and set `FRONTEND_URL` to its public HTTPS origin. [Eastwoods deployment file](docker-compose.coolify.yaml) · [Coolify Compose reference](https://coolify.io/docs/applications/builds/docker-compose)
- The Coolify build uses the community edition and excludes the Enterprise, Stripe, Dialogflow, Google Translate, and Datadog dependencies. Microsoft Entra sign-in and Outlook shared inboxes use the community build. Keep the PostgreSQL vector extension for schema preparation.
- On a fresh installation, let Coolify generate the PostgreSQL and Redis passwords, the Rails signing secret, and three separate Active Record encryption values. The app uses the generated Rails service URL by default. Provide the Microsoft Entra credentials, Outlook app credentials, and SMTP relay settings for the integrations you use.
- On an existing installation, keep the same Coolify resource and volumes. Preserve any configured `POSTGRES_PASSWORD`, `REDIS_PASSWORD`, `SECRET_KEY_BASE`, `ACTIVE_RECORD_ENCRYPTION_*` values, and public URL. Explicit settings take precedence over generated defaults. Back up the effective keys with the database before migrating to a different resource.
- When upgrading from the unprefixed service names, stop the old stack before redeploying so only one PostgreSQL process uses the data volume. Reload the Compose definition and reassign the existing public domain to `eastwoods-helpdesk-rails` on port `3000`. If `POSTGRES_HOST`, `DATABASE_URL`, or `REDIS_URL` explicitly points to a bundled store, replace the old hostname with `eastwoods-helpdesk-postgres` or `eastwoods-helpdesk-redis`, preserving other connection settings.
- Keep runtime settings, including Microsoft and mail credentials, out of build arguments. The `eastwoods-helpdesk-prepare` service runs `bundle exec rails db:chatwoot_prepare` before Rails and Sidekiq start. After deployment, verify that `eastwoods-helpdesk-prepare` exited successfully, open `/health` on the public domain, and check the Sidekiq logs.
