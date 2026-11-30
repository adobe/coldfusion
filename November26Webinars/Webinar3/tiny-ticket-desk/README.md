# Tiny Ticket Desk for Webinar 3

Open [the ticket queue](http://localhost:8500/November2026Webinars/Webinar3/tiny-ticket-desk/tickets/list.cfm) on Adobe ColdFusion 2025 Update 8 or newer with the AI package installed. Keep `tiny-ticket-desk/` beside `data/`. The ColdFusion service account needs write access to `data/`. On first use, the app copies `tickets.seed.json` to `tickets.json` if the working file is missing.

## Rehearse the knowledge-base demo

1. Open **Can my deleted project be restored?** and click **Answer from Knowledge Base**. Look for the 30-day Pro recovery window, how to start a restoration request, and the score for `project-recovery.md`.
2. Open **Moving a seat to a replacement employee** and click the same button. Look for the immediate-transfer exception for employee departures and the score for `seat-transfers.md`.
3. Use **New ticket** to ask whether remote employees receive a free lunch benefit. The four policies do not cover employee benefits. The answer should say the information is unavailable.

The four supplied policies live in `knowledge/`. At application startup, `components/KnowledgeService.cfc` creates a native chat model and an in-memory vector store, then calls `ingest()` on the `SimpleRAG` service. Restarting the application rebuilds the index. **Answer from Knowledge Base** posts the open ticket’s ID and session token to `tickets/actions/answerFromKnowledge.cfm`. The action reads the saved subject and description and passes them to `ask()`. On this build the answer is in `result.message`, and each entry in `result.metadata.sources` carries the retrieved chunk’s filename and similarity score. Two chunks from one file can produce two scores.

The 700-character chunk size keeps the seat-transfer exception and its required details together. A minimum similarity of 0.75 filtered out unrelated policies for the benefits question during rehearsal. The overlap is 50 characters and the service returns up to three matching chunks.

### Observed rehearsal

These browser results came from an isolated instance of the installed ColdFusion 2025 Update 9 runtime, using the four supplied files and the configured OpenAI models. Scores, durations and wording can vary.

| Ticket | Answer shown (abridged) | Retrieved chunks and similarity | Duration |
| --- | --- | --- | --- |
| Can my deleted project be restored? | An 11-day-old deletion is inside the Pro plan’s 30-day window. Support can begin restoration with the project name and approximate deletion date. | `project-recovery.md` 0.82 and 0.78 | 2,706 ms |
| Moving a seat to a replacement employee | An administrator can transfer the seat immediately under the departure exception. Provide both employees’ emails and the account or organization name. | `seat-transfers.md` 0.83 | 1,745 ms |
| Remote employee benefits | “This information is unavailable in the internal knowledge base.” | No matches | 1,475 ms |

### ColdFusion setup

The knowledge service uses the existing OpenAI key file at `cfusion/secrets/tiny-ticket-desk/apikey.txt`, the configured chat model (`gpt-5.4-mini` by default), and `text-embedding-3-small`. In `cfusion/lib/pathfilter.json`, add the absolute knowledge directory and its four Markdown file paths to `documentaccesspaths`, preserving the existing semicolon-separated entries. Restart the ColdFusion application server after changing this setting. [Adobe document access setup](https://guides.adobe.com/coldfusion/en/docs/coldfusion-ai-guide/prerequisites-and-setup.html)

## Rehearse the Webinar 2 features

1. In **Ticket queue**, open **Invoice total looks wrong**. Click **Generate AI draft**, then **Analyze ticket**. The response editor keeps the draft. Compare `suggestedNextStep` in **Model JSON** with **Next step**. The recommendation may vary on each run.
2. Click **Save response** to keep the draft across the follow-up form submission. Expand **Record a customer follow-up (demo)**, enter `The invoice number is INV-0042.` and click **Add customer reply**.
3. Analyze again. Find `INV-0042` in the conversation, the model JSON and the extracted field. Check whether the recommendation makes use of the new information.
4. Open **Admin user cannot sign in** and analyze it. Look for **Login / Access** and a recommendation that addresses the invalid token after the password reset.
5. Choose **Ticket queue → Reset demo → Reset all tickets** to restore this webinar’s six seeded tickets. Reset also clears the existing invoice follow-up, so you can rehearse invoice extraction from the beginning.

## Model configuration

The settings at the top of Application.cfc select the provider, base URL and model for the draft and analysis buttons. The default uses Webinar 1’s OpenAI endpoint and gpt-5.4-mini. Only the openai provider reads the configured server-side key file outside the web root.

For a local rehearsal of draft and analysis, set aiProvider to `ollama`, aiBaseUrl to `http://localhost:11434` and aiModel to the exact name of an installed Ollama chat model that supports JSON. Each of these two actions calls ColdFusion’s native ChatModel().chat() once. The installed AI package requires a positive maxRetries setting, so the client can retry a failed HTTP request once. The Webinar 3 knowledge-base demo uses the OpenAI configuration.

Analysis uses `responseFormat="json_object"` for OpenAI and `responseFormat="json"` for Ollama. A request-level check on this installation found that the documented `"json"` value omitted the response format on the OpenAI request. Drafts use the default text mode. [Adobe ChatModel reference](https://guides.adobe.com/coldfusion/en/docs/coldfusion-ai-guide/llmmodel.html)

## Follow the request

Both buttons use assets/ticket.js to POST the ticket ID and session token. The action loads the saved ticket. Generate AI draft uses the entire conversation and places its reply in the editor. Only **Save response** or **Send (demo)** persists a reply.

For **Analyze ticket**, tickets/actions/analyzeTicket.cfm passes the ticket and TicketService’s product-area list to AIService.analyzeTicket(). The analysis prompt includes the subject, original description and customer follow-ups in order. ColdFusion parses the model’s JSON once and validates four string fields. It checks the product-area label, verifies any extracted invoice number against the customer’s text, and requires a nonblank recommendation. The panel displays the original JSON alongside the parsed values and uses the model’s `suggestedNextStep` verbatim for **Next step**. Analysis results last for the current page view.
