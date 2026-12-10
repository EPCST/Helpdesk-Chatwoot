# Microsoft Entra sign-in for agents

Register a **Web** application in Microsoft Entra ID for accounts in your organizational directory only. Register the exact HTTPS redirect URI `https://YOUR-HELPDESK/omniauth/microsoft_entra/callback`. The login uses the OpenID Connect authorization code flow with PKCE and the `openid` and `profile` scopes. The existing Outlook inbox integration has separate credentials.

Set `FRONTEND_URL` to the public helpdesk origin. Set `MICROSOFT_ENTRA_TENANT_ID` to the Directory (tenant) ID, `MICROSOFT_ENTRA_CLIENT_ID` to the Application (client) ID, and `MICROSOFT_ENTRA_CLIENT_SECRET` to the secret **value**. Apply the database migration and restart the web and worker processes. Configure your Entra assignment and Conditional Access policies for this application.

In **Super Admin → Users**, edit an existing confirmed agent who belongs to an active account. In **Microsoft Entra identity (Tenant ID/Object ID)**, enter the directory tenant ID, a slash, and the user's Object ID from Entra → Users. Save. The agent can now choose **Sign in with Microsoft** on the regular helpdesk login page. Chatwoot uses the agent's current memberships and applies its MFA policy at sign-in.

Clear the identity field to unlink the agent. Unlinking stops new Microsoft logins. Existing Chatwoot sessions can be revoked separately. Local email/password login remains available for recovery. To disable Microsoft login installation-wide, remove all three Entra environment variables and restart.

Self-hosted installs hide Enterprise navigation, help and upgrade links by default. Set `HIDE_ENTERPRISE_LINKS=false` and restart to restore those links.

## Running the browser test locally

Use a dedicated test database and Redis database. Set `RAILS_ENV=test`, `POSTGRES_DATABASE` to your test database name ending in `_test`, and `REDIS_URL` to the test Redis URL. Set `FRONTEND_URL=http://localhost:56439`, both Entra IDs to test UUIDs and the Entra secret to a dummy value. The test provider signs tokens locally and simulates Microsoft discovery and the authorization exchange.

From the project root, run `bundle exec rails db:prepare`, `pnpm exec vite build --mode production`, then `VITE_RUBY_PUBLIC_OUTPUT_DIR=vite VITE_RUBY_AUTO_BUILD=false bundle exec puma -b tcp://127.0.0.1:56439 tests/playwright/microsoft-entra/provider.ru`. From `tests/playwright`, run `pnpm install --frozen-lockfile`, `pnpm exec playwright install chromium` and `pnpm exec playwright test -c microsoft-entra/playwright.config.ts`.
