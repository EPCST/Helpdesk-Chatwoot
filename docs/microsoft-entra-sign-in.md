# Microsoft Entra sign-in for agents

Register a **Web** application in Microsoft Entra ID for accounts in your organizational directory only. Register the exact HTTPS redirect URI `https://YOUR-HELPDESK/omniauth/microsoft_entra/callback`. The login uses the OpenID Connect authorization code flow with PKCE and the `openid` and `profile` scopes.

For **Settings → Inboxes → Add Inbox → Email → Microsoft**, set `AZURE_APP_ID` (Application/client ID) and `AZURE_APP_SECRET` (secret value) at runtime, or enter them in **Super Admin → Settings → Microsoft**. A nonblank Super Admin value takes precedence for that setting. Register the Outlook Web redirect URI `https://YOUR-HELPDESK/microsoft/callback` on the Outlook app registration.

Set `FRONTEND_URL` to the public helpdesk origin. Set `MICROSOFT_ENTRA_TENANT_ID` to the Directory (tenant) ID, `MICROSOFT_ENTRA_CLIENT_ID` to the Application (client) ID, and `MICROSOFT_ENTRA_CLIENT_SECRET` to the secret **value**. In Coolify, make these four variables available at runtime to the web and worker services. Turn off build-time availability for the Microsoft credentials. Apply the database migration and restart the web and worker processes. Configure your Entra assignment and Conditional Access policies for this application.

In **Super Admin → Users**, edit an existing confirmed agent who belongs to an active account. In **Microsoft Entra identity (Tenant ID/Object ID)**, enter the directory tenant ID, a slash, and the user's Object ID from Entra → Users. Save. The agent can now choose **Sign in with Microsoft** on the regular helpdesk login page. Chatwoot uses the agent's current memberships and applies its MFA policy at sign-in.

Clear the identity field to unlink the agent. Unlinking stops new Microsoft logins. Existing Chatwoot sessions can be revoked separately. To remove Microsoft login installation-wide, first turn off the Microsoft-only setting below, then remove the three Entra environment variables and restart.

Self-hosted installs hide Enterprise navigation, help and upgrade links by default. Set `HIDE_ENTERPRISE_LINKS=false` and restart to restore those links.

## Running the browser test locally

Use a dedicated test database and Redis database. Set `RAILS_ENV=test`, `POSTGRES_DATABASE` to your test database name ending in `_test`, and `REDIS_URL` to the test Redis URL. Set `FRONTEND_URL=http://localhost:56439`, both Entra IDs to test UUIDs and the Entra secret to a dummy value. The test provider signs tokens locally and simulates Microsoft discovery and the authorization exchange.

From the project root, run `bundle exec rails db:prepare`, `pnpm exec vite build --mode production`, then `VITE_RUBY_PUBLIC_OUTPUT_DIR=vite VITE_RUBY_AUTO_BUILD=false bundle exec puma -b tcp://127.0.0.1:56439 tests/playwright/microsoft-entra/provider.ru`. From `tests/playwright`, run `pnpm install --frozen-lockfile`, `pnpm exec playwright install chromium` and `pnpm exec playwright test -c microsoft-entra/playwright.config.ts`.

## Require Microsoft for agent sign-in

In **Super Admin → Settings → Agent sign-in**, set **Require Microsoft SSO for agent sign-in** to **True** and choose **Save changes**. First verify that a linked agent can sign in with Microsoft. The setting applies to new dashboard sign-ins across all workspaces immediately. Existing sessions continue. New invitations use email confirmation followed by Microsoft sign-in.

The default is **False**. To restore password sign-in, use the same setting in the separate Super Admin console at `/super_admin`. The console retains its own password and MFA sign-in.

To run the browser regression on a dedicated test installation, configure Entra and a Super Admin who also has an agent account. Set `SSO_TEST_BASE_URL`, `TEST_USER_EMAIL`, and `TEST_USER_PASSWORD`, then run `pnpm exec playwright test --config microsoft-only.config.ts` from `tests/playwright`.
