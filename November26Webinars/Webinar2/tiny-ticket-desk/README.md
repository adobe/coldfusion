# Tiny Ticket Desk for Webinar 2

Open [Tiny Ticket Desk](http://localhost:8500/November2026Webinars/Webinar2/tiny-ticket-desk/index.cfm) on Adobe ColdFusion 2025 Update 8 or newer with the AI package installed. Keep the app alongside the Webinar2 data folder. On first use, the app copies tickets.seed.json to tickets.json if the working file is missing. The ColdFusion service account needs write access to that folder.

## Rehearse the demo

1. In **Ticket queue**, open **Invoice total looks wrong**. Click **Generate AI draft**, then **Analyze ticket**. The response editor keeps the draft. Compare `suggestedNextStep` in **Model JSON** with **Next step**. The recommendation may vary on each run.
2. Click **Save response** to keep the draft across the follow-up form submission. Expand **Record a customer follow-up (demo)**, enter `The invoice number is INV-0042.` and click **Add customer reply**.
3. Analyze again. Find `INV-0042` in the conversation, the model JSON and the extracted field. Check whether the recommendation makes use of the new information.
4. Open **Admin user cannot sign in** and analyze it. Look for **Login / Access** and a recommendation that addresses the invalid token after the password reset.
5. Choose **Ticket queue → Reset demo → Reset all tickets** to restore this webinar’s four seeded tickets.

## Model configuration

The settings at the top of Application.cfc select the provider, base URL and model for both buttons. The default uses Webinar 1’s OpenAI endpoint and gpt-5.4-mini. Only the openai provider reads the configured server-side key file outside the web root.

For a local rehearsal, set aiProvider to `ollama`, aiBaseUrl to `http://localhost:11434` and aiModel to the exact name of an installed Ollama chat model that supports JSON. Each click calls ColdFusion’s native ChatModel().chat() once. The installed AI package requires a positive maxRetries setting, so the client can retry a failed HTTP request once.

Analysis uses `responseFormat="json_object"` for OpenAI and `responseFormat="json"` for Ollama. A request-level check on this installation found that the documented `"json"` value omitted the response format on the OpenAI request. Drafts use the default text mode. [Adobe ChatModel reference](https://guides.adobe.com/coldfusion/en/docs/coldfusion-ai-guide/llmmodel.html)

## Follow the request

Both buttons use assets/ticket.js to POST the ticket ID and session token. The action loads the saved ticket. Generate AI draft uses the entire conversation and places its reply in the editor. Only **Save response** or **Send (demo)** persists a reply.

For **Analyze ticket**, tickets/actions/analyzeTicket.cfm passes the ticket and TicketService’s product-area list to AIService.analyzeTicket(). The analysis prompt includes the subject, original description and customer follow-ups in order. ColdFusion parses the model’s JSON once and validates four string fields. It checks the product-area label, verifies any extracted invoice number against the customer’s text, and requires a nonblank recommendation. The panel displays the original JSON alongside the parsed values and uses the model’s `suggestedNextStep` verbatim for **Next step**. Analysis results last for the current page view.
