# Tiny Ticket Desk — With AI Assist

The complete ticket and response workflow, plus one small assist: generate an editable reply in the response field. Reps can type manually or use AI, then save or mock-send their response. No real email is delivered.

## Run and compare

Open [With AI assist](http://localhost:8500/November2026Webinars/Webinar1/tiny-ticket-desk-post-ai/index.cfm). Use Adobe ColdFusion 2025 Update 8 or newer with the AI package installed. No framework, database, or build is required.

Both versions use **../data/tickets.json**. Keep the parent webinar folder and shared data with this app. Create a ticket in **Before AI**, then click **With AI** in the header to generate a reply for that same ticket. Conversation messages, saved drafts, and ticket status are shared.

## Configure and demonstrate

All AI settings are at the top of Application.cfc. The model is defined once there and passed to AIService.init(). Every generation calls GPT-5.4 Mini through ColdFusion's built-in ChatModel(). The API key is read from the server-only file configured by aiApiKeyFile, outside the web root.

GPT-5.4 Mini uses its default no-reasoning behavior. This installed native integration cannot set reasoning effort or recognize GPT-6 model names. See the parent README for compatibility details and references.

```text
generateTicketReply(ticket)
  → buildTicketReplyPrompt(ticket)
  → callModel(prompt)       // native ChatModel().chat()
```

The prompt includes product area, urgency, subject, and the entire conversation, starting with the original description as Customer. Replies are serialized as an ordered JSON array with customer/support roles. AI drafts the next Support reply using previous questions and answers, without asking again for information already provided. Unsent drafts and customer name/email fields are omitted. It asks for a concise, plain-text reply without Markdown. AIService returns the model's text directly, without Markdown stripping or a word-count filter. TicketService validates each saved/sent response and customer follow-up as nonempty and at most 6,000 characters. Output is displayed as escaped plain text. Free-text ticket details and replies are not automatically redacted.

The response field is always available for typing. Clicking **Generate AI draft** uses a short fetch handler in assets/draft.js. generateDraft.cfm loads the ticket, calls native ChatModel() through AIService, and returns JSON. The script fills the textarea without refreshing or scrolling the page. This text remains unsaved until the rep chooses Save or Send. Existing text requires replacement confirmation; generation errors leave it intact.

**Save response** and **Send (demo)** both use an ordinary form POST to saveResponse.cfm. Save stores a draft outside the conversation; Send appends the current editor text as a timestamped Support message and clears the editor for the next response. Earlier replies stay in the thread. Neither action calls a model or delivers email. Ticket status remains manual.

Use **Record a customer follow-up (demo)** to append the next Customer message, then generate another draft. Both versions display the same conversation, oldest first. Save a draft before switching versions or submitting another form. The original request stays in description, subsequent replies in messages, and the current draft in response. Every AI call rebuilds the full conversation from this ticket's saved data; it does not share model memory between tickets.

JavaScript is required only for AI generation. Manual responses, Save, and Send remain available without it.

Use **Ticket queue → Reset demo → Reset all tickets** to restore the default tickets in both versions. Cancel leaves the data unchanged. Defaults come from the shared data/tickets.seed.json file.

See **../README.md** for the complete code walkthrough, test commands, key location, and demo limitations.
