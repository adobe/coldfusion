# Tiny Ticket Desk

Webinar 1: **Start Small: Adding Your First AI Feature to a ColdFusion App**

Two plain CFML versions demonstrate the same support workflow. Both use **one shared data/tickets.json file** and provide a conversation thread, response editor, Save response, and Send (demo). The AI version adds one button that drafts text using the full conversation.

## Run the demo

Open the [demo launcher](http://localhost:8500/November2026Webinars/Webinar1/index.cfm).

Requirements: Adobe ColdFusion 2025 Update 8 or newer with the AI package installed, write permission to the shared data file, and an OpenAI API key for live replies. No database, framework, build, or Node installation is needed to run the application. Keep both app folders, the data folder, and the shared navigation files together when moving the demo.

1. In **Before AI**, create a ticket and open it. Type a response manually and click **Save response**.
2. Click **With AI** in the header. The same ticket and saved response stay available.
3. Click **Generate AI draft**. Confirm replacement if the editor already contains text.
4. The draft appears in the field without a refresh or scroll change. Edit it, then choose **Save response** or **Send (demo)**.
5. Choose **Send (demo)** to add the reply to the conversation as **Support**. The editor clears for the next response.
6. Expand **Record a customer follow-up (demo)**, enter the customer's next message, and click **Add customer reply**.
7. Generate another draft. AI sees the original request and every Customer and Support reply in order.
8. Switch back to **Before AI** to show the same conversation and saved draft in the original interface.

Both versions can save or mock-send manually typed responses and record customer follow-ups. Save keeps an editable draft outside the conversation. Send appends the current editor text as a Support message with a timestamp, then clears the draft; it never emails anything or changes ticket status. Sent replies remain in the thread when a new draft is saved. AI generation only fills the editor; it does not save or send. Unsaved edits are not carried between pages, so save a draft before switching versions or submitting another form.

## AI configuration: one place

Edit the settings at the top of **tiny-ticket-desk-post-ai/Application.cfc**. The model name is defined only there and passed to AIService.init().

- **aiModel**: the selected OpenAI model; currently GPT-5.4 Mini.
- **aiBaseUrl**: the OpenAI endpoint used by ColdFusion's built-in client.
- **aiApiKeyFile**: the server-only file containing the key.

Every draft generation uses native ChatModel().chat(prompt). Settings apply on the next request; clear the template cache if ColdFusion's Trusted Cache is enabled.

The key is stored outside the web root at **C:/ColdFusion2025alpha/cfusion/secrets/tiny-ticket-desk/apikey.txt**. The configuration resolves that location relative to this server's web root. Give the ColdFusion service account read access. The key is read only when generating a live reply and is never embedded in source or displayed.

### Model compatibility

GPT-5.4 Mini was verified with a real draft through this installation's built-in ChatModel(). It supports Chat Completions and defaults to no reasoning, so no reasoning override is needed. See [OpenAI's model reference](https://developers.openai.com/api/docs/models/gpt-5.4-mini) and [Adobe's ChatModel reference](https://guides.adobe.com/coldfusion/en/docs/coldfusion-ai-guide/llmmodel.html).

This installed ColdFusion AI package does not expose a reasoning-effort option. Its bundled token counter also does not recognize GPT-6 model names. Astra with low reasoning therefore is not supported by this installation's native integration. The application uses only ChatModel() for provider communication, with no custom HTTP client, proxy, or SDK workaround.

AIService.callModel() sets a 30-second timeout, one retry, and disables request/response logging. It omits temperature and legacy maxTokens for compatibility. The prompt asks for a concise, plain-text reply without Markdown. The service returns the model's text directly, with no Markdown stripping or word-count filter.

## Code walkthrough

```text
new.cfm → actions/create.cfm → TicketService.create() → shared data/tickets.json
detail.cfm → actions/updateStatus.cfm → TicketService.updateStatus()
detail.cfm → actions/saveResponse.cfm → TicketService.saveResponse()
                                      → Save draft or append Support message (demo)
detail.cfm → actions/addCustomerReply.cfm → TicketService.addCustomerReply()
                                         → Append Customer message

The AI version adds:
Generate AI draft → draft.js fetch() → actions/generateDraft.cfm
                                    → AIService.generateTicketReply()
                                    → JSON → response textarea (unsaved)
```

Application.cfc creates the services and checks POST requests and form tokens. Both applications resolve the same absolute data path, so their ticket services also use the same named file lock. Read/change/write operations run within that lock, including concurrent updates from different versions.

Each version retains the same TicketService.cfc for an easy before/after code comparison. getFieldLimits() defines ticket input limits. getResponseMaxLength() supplies the response and customer follow-up limits. saveResponse() either stores a draft in response or appends a Support reply to messages. addCustomerReply() appends a Customer reply. Roles are assigned by these methods, never accepted from the form. There is no mail client or email delivery code.

The original customer message stays in description. Later replies live in the ordered messages array, each with role (customer or support), text, and createdAt. The conversation view displays the original request followed by those replies. The response field holds only the current unsent draft. Sent time comes from the Support message itself, so there is no separate sent marker to keep in sync.

The response editor is always present, even before anything is generated. Save response and Send use ordinary POST forms. Only the AI button uses a short fetch handler, calling the local ColdFusion action and placing the returned text into the textarea. All provider communication remains in native ChatModel(). JavaScript is needed for the AI button; manual editing, Save, and Send work without it. While a draft is being generated, the editor and its buttons are temporarily locked to avoid overwriting new edits. A failed generation keeps the text in the editor.

All AI logic stays in components/AIService.cfc: build the prompt and call native ChatModel(). The prompt includes product area, urgency, subject, and the full conversation as an ordered JSON array of role/text pairs, beginning with the original description as Customer. It asks for the next Support response, accounting for previous answers and avoiding questions already answered. Unsent drafts, customer name/email fields, ticket IDs, and session information are omitted. Free-text descriptions and replies are not automatically redacted. TicketService validates each saved/sent response and customer follow-up as nonempty and at most 6,000 characters. Conversation history is not truncated; exceptionally long threads remain subject to the model's context limit.

Pages escape customer text and display dates in UTC. The version switcher lives once in demo-navigation.cfm and demo-navigation.css. It preserves the current page and ticket ID.

For a direct code comparison, run from the webinar folder:

```powershell
git diff --no-index -- ./tiny-ticket-desk-pre-ai ./tiny-ticket-desk-post-ai
```

Git returns exit code 1 when differences exist; that is expected.

## Reset the shared sample data

Open **Ticket queue → Reset demo** in either version, then click **Reset all tickets** on the confirmation page. Cancel returns to the queue without changing anything.

The reset restores the shared data/tickets.seed.json file under the same named lock used for other ticket updates. It requires a POST with a valid form token. Edit that seed file if you want a different starting dataset for future walkthroughs.

As a command-line alternative, while neither version is being used, run from the **webinar folder**:

```powershell
Copy-Item -LiteralPath ./data/tickets.seed.json -Destination ./data/tickets.json -Force
```

This resets **both versions** to the original four tickets, all New with their original customer requests and no drafts or conversation replies. It removes current tickets and edits. No restart is needed. There is no automatic reset.

The shared-data migration preserved five unique tickets, retaining the most recently updated version of each duplicate ID, including its status and saved draft. Original files were archived outside the web root under **C:/ColdFusion2025alpha/cfusion/backups/tiny-ticket-desk/2026-11-04T20-19-25-315Z**.

Adding the response editor preserved existing draft text in the new response field. The data before that change is archived under **C:/ColdFusion2025alpha/cfusion/backups/tiny-ticket-desk/response-editor-2026-11-04T22-09-09-959Z**.

Adding conversations preserved the existing sent reply as a Support message and retained unsent drafts. The data before that change is archived under **C:/ColdFusion2025alpha/cfusion/backups/tiny-ticket-desk/conversation-2026-11-05T01-50-44.904Z**.

## Verification

With ColdFusion running, use Node.js 22+ for the optional smoke test:

```powershell
node tests/smoke-test.mjs
# Include one real paid model request through native ChatModel():
node tests/smoke-test.mjs --live
# If the demo is served at a different URL:
node tests/smoke-test.mjs http://localhost:8500/path/to/Webinar1 --live
# Retain the disposable copy for a browser walkthrough:
node tests/smoke-test.mjs --live --keep
```

Tests use disposable copies and their own shared ticket file. They cover validation, escaped output, form tokens, draft preservation, mocked Send, Customer/Support message roles and order, complete conversation context, exclusion of unsent drafts and unrelated tickets, JSON draft generation, provider failures, concurrent writes, and restoring defaults from either version. The mock provider receives a dummy key. The optional live check uses the configured model and real key for one synthetic conversation. Test copies are removed afterward unless --keep is supplied; presenter data is untouched.

## Demo limits

This is a local demonstration with no authentication or real email delivery. JSON files are inside the web root and directly accessible; use fictional ticket data. Named locks coordinate one ColdFusion JVM, with no crash recovery or multi-server coordination. Drafts require human review. Sent replies are kept in order; drafts have no edit history or conflict detection between simultaneous reviewers.
