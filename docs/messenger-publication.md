# Publish Eastwoods Helpdesk on Meta

The Meta app is currently unpublished. The Publish screen lists the privacy policy, data deletion instructions and business verification. Enter the terms of service in the app’s basic settings as well. Check the Messenger use case separately for permission approvals. The app connects EPCST’s own Page to a staff inbox.

## App settings → Basic

| Field | Proposed entry |
| --- | --- |
| Display name | Eastwoods Helpdesk |
| App domain | `helpdesk.epcst.edu.ph` |
| Website | `https://helpdesk.epcst.edu.ph/` |
| Terms of Service URL | `https://helpdesk.epcst.edu.ph/terms-of-service` |
| Privacy policy URL | `https://helpdesk.epcst.edu.ph/privacy-policy` |
| User data deletion | Choose the instructions URL option and enter `https://helpdesk.epcst.edu.ph/data-deletion` |
| Contact email | Use a monitored college mailbox that the administrator can verify |
| App icon | Use the [Eastwoods Helpdesk icon](../public/favicon-512x512.png) if the upload dialog accepts 512 × 512 |

Keep **Eastwoods Professional College** if that is the approved app name. The shorter product name matches the staff sign-in page and tells administrators what they are connecting. Use the exact registered name from institutional records for business verification. Follow [Meta’s naming and logo guidance](https://developers.facebook.com/docs/app-review/resources/logos/).

**App description**

> Eastwoods Helpdesk lets authorized college staff respond to questions sent to the college’s Facebook Page. Staff can read the conversation, assign it to an office and reply through Messenger. Students, parents and other visitors use Messenger without a helpdesk login.

## Before entering the URLs

1. Have EPCST review the [English terms, privacy notice and deletion instructions](../config/locales/en.yml) under `messenger_privacy`. Confirm the registered name, postal address, monitored request channel, handling of minors’ data, processing grounds, recipients, retention periods and backup practices. Include a dedicated contact address if available. Review the [National Privacy Commission’s disclosure guidance](https://privacy.gov.ph/the-right-to-be-informed/).
2. Test a deletion request using dummy records. Confirm staff can see requests in the Page inbox even if webhook delivery fails. Confirm who verifies the requester, handles linked records and attachments, documents any retention obligations and replies privately. The instructions initiate manual processing. They do not implement a deletion callback.
3. Deploy the approved branch through the normal Coolify build. No database migration is needed. Open all three URLs in a signed-out browser. Confirm the page titles and links, including on mobile. A login prompt, redirect to the dashboard or missing stylesheet needs investigation before submission.
4. Save all three URLs in Meta. The separate Chatwoot installation settings `PRIVACY_URL` and `TERMS_URL` point to the vendor’s general pages. These new pages cover Messenger only. Review the site-wide notices separately.

## Publish → Start Verification

An authorized college representative should select the correct business portfolio and compare its registered name, address and contact information with official documents. Complete the verification method Meta offers and provide supporting records only through Meta’s secure interface. Keep documents and verification codes out of the repository. Check the result in **Publish**.

## Check access under Use cases and Review

Open **Engage with customers on Messenger from Meta**. Check which permissions are active, which are limited to app roles and which Meta asks to review. Confirm why **Manage everything on your Page** is enabled before changing it. Avoid requesting unrelated publishing, advertising or Page management capabilities.

The [Facebook login scope list](../app/javascript/dashboard/helper/facebookScopes.js) shows what the helpdesk requests. It does not establish which permissions require Advanced Access. Use the explanations below only for features you can demonstrate.

| Permission or feature | Suggested explanation and demonstration |
| --- | --- |
| `pages_messaging` | We receive questions sent to the college Page and reply as the Page. Show a test inquiry reaching the inbox and the reply arriving in Messenger. |
| `pages_show_list` | We display Pages the signed-in administrator can manage so they can select the college Page. Show the Page picker. |
| `pages_manage_metadata` | We subscribe the chosen Page to webhook events so new messages and delivery updates reach the inbox. Show the subscription and an incoming test message. |
| `pages_read_engagement` | We read the selected Page’s name to identify the connected inbox. Show the selected Page and its name in the helpdesk. Verify the actual permission dependency before requesting expanded access. |
| `business_management` | The login flow requests this scope. Confirm whether selecting a portfolio-owned Page requires it in this setup. Do not claim that the helpdesk administers businesses without evidence. |
| Business Asset User Profile Access | If requested, show how available sender names and profile pictures help staff distinguish contacts. Use a test profile. |

### Reviewer instructions and recording plan

Use an isolated workspace and a test Page with synthetic contacts. Supply the actual test URL, test Page name and working reviewer access through Meta’s private review fields. Keep production credentials, student conversations, tokens and app secrets out of the recording.

1. Start signed out. Sign in to the test helpdesk using the reviewer account. Open **Settings → Inboxes → Add Inbox → Facebook**.
2. Authorize Facebook access, show the permission screens and select the test Page. Create the inbox and add the test agent. Use a fresh test Page for this step because connected Pages are hidden in the picker.
3. From a permitted test profile, message that Page with “What time does the admissions office open?” Show the incoming message in **Conversations → All**. Show the assigned team and available sender details.
4. Reply “Thanks for checking. Which campus are you asking about?” Show the reply in the same Messenger thread. Include the evidence for each requested permission in the relevant recording. See [Meta’s screen recording guide](https://developers.facebook.com/docs/app-review/submission-guide/screen-recordings/).

## Verify delivery

- Keep the Messenger callback at `https://helpdesk.epcst.edu.ph/bot`. Check the correct Page’s subscription to `messages`, `message_echoes`, `message_reads`, `message_deliveries` and `messaging_postbacks`. Never enter the deletion URL here.
- The live sign-in configuration specified `v18.0` during preparation. [Meta’s version table](https://developers.facebook.com/docs/graph-api/changelog/versions) lists its retirement on January 26, 2026. Test a supported SDK version using **Super Admin → Settings → Facebook** in staging. Verify Page selection, reauthorization and other Meta login flows before changing production. Check the webhook subscription version separately.
- After Meta permits public messaging and the app is published, ask someone without an app role to send a fresh message. Check it in the Page’s own inbox, then in Eastwoods Helpdesk. Reply and confirm receipt. An administrator-only test cannot confirm public access.
- If delivery fails, compare the test time with Meta’s delivery status, Rails `POST /bot` and Sidekiq `Webhooks::FacebookEventsJob`. Check inbox visibility and filters before changing credentials. Avoid copying personal message content into support logs.

References include the [Messenger quick start](https://developers.facebook.com/docs/messenger-platform/getting-started/quick-start) and [Chatwoot Facebook setup guide](https://developers.chatwoot.com/self-hosted/configuration/features/integrations/facebook-channel-setup).
