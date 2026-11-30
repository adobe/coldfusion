# Tiny Ticket Desk — Before AI

A small support-ticket app built with plain CFML and JSON storage. It has no AI service, prompt, generation action, or provider configuration.

## Run and compare

Open [Before AI](http://localhost:8500/November2026Webinars/Webinar1/tiny-ticket-desk-pre-ai/index.cfm) through the ColdFusion server. No database, framework, or build is required.

Both versions read and write the parent folder's **data/tickets.json**. Give the ColdFusion service account write permission and keep the shared data and webinar navigation files with the app folders when moving the demo.

Create a ticket, review it, and change its status. Type into **Response to customer**, then choose **Save response** or **Send (demo)**. Save keeps an editable draft outside the conversation. Send appends a timestamped **Support** reply to the thread and clears the editor; it never delivers email. Previous replies stay in the thread. Ticket status remains a separate manual action.

Expand **Record a customer follow-up (demo)** to add the next **Customer** message. The original request appears first, followed by all replies in order. Save any draft before submitting another form or switching versions.

Click **With AI** in the header to open the same conversation and draft with an additional Generate AI draft button. That button uses the full thread for context. Both versions can record customer replies, edit drafts, save, and mock-send responses.

## Code tour

- Application.cfc: creates the ticket service using the shared data path; checks POST requests and form tokens.
- tickets/new.cfm and tickets/actions/create.cfm: ticket intake.
- tickets/list.cfm and tickets/detail.cfm: queue and ticket view.
- tickets/actions/updateStatus.cfm: manual status changes.
- tickets/actions/saveResponse.cfm: save a draft or append a Support reply for the demo.
- tickets/actions/addCustomerReply.cfm: append a Customer follow-up.
- components/TicketService.cfc: validation, UUIDs, named file locks, JSON persistence, and UTC timestamps.
- includes/ and assets/app.css: page fragments and styling.

Customer and Support text is escaped on display. TicketService.getFieldLimits() supplies ticket input limits, while getResponseMaxLength() supplies the response and customer follow-up limits. saveResponse() handles both Save and mocked Send. The response field holds the unsent draft; messages holds the replies with role, text, and createdAt. Both apps resolve the same absolute file path and therefore share the same named lock.

Use **Ticket queue → Reset demo → Reset all tickets** to restore the default tickets in both versions. The confirmation page also offers Cancel. Defaults come from the shared data/tickets.seed.json file.

See **../README.md** for the demo walkthrough and verification. This is a local demo with no authentication, no email sending, and no database recovery; use fictional ticket data.
