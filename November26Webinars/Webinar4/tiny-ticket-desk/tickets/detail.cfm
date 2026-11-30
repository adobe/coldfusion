<cfscript>
param name="url.id" default="";
param name="url.notice" default="";
param name="url.error" default="";
ticket = request.tickets.getById(url.id);
request.activePage = "queue";
if (structIsEmpty(ticket)) {
    cfheader(statuscode=404);
    request.errorMessage = "This ticket could not be found. It may have been removed when the sample data was reset.";
    include "../includes/error.cfm";
    abort;
}
request.pageTitle = ticket.subject;
responseMaxLength = request.tickets.getResponseMaxLength();
responseText = ticket.response;
if (structKeyExists(session, "responseForm")) {
    if (session.responseForm.id == ticket.id) responseText = session.responseForm.response;
    structDelete(session, "responseForm");
}
customerReplyText = "";
if (structKeyExists(session, "customerReplyForm")) {
    if (session.customerReplyForm.id == ticket.id) customerReplyText = session.customerReplyForm.message;
    structDelete(session, "customerReplyForm");
}
notices = {created: "Ticket created. Your team can take it from here.", status: "Status updated.", saved: "Response saved as a draft.", sent: "Response added to the thread as Support (demo). No email was delivered.", customer: "Customer follow-up added to the thread."};
errors = {status: "Please choose a valid status and try again.", save: "Please enter a response of between 1 and " & numberFormat(responseMaxLength, ",") & " characters.", customer: "Please enter a customer follow-up of between 1 and " & numberFormat(responseMaxLength, ",") & " characters."};
</cfscript>
<cfinclude template="../includes/header.cfm">
<cfoutput>
<a class="back-link" href="list.cfm">← Back to queue</a>
<cfif structKeyExists(notices, url.notice)><div class="notice" role="status">#notices[url.notice]#</div></cfif>
<cfif structKeyExists(errors, url.error)><div class="notice error" role="alert">#errors[url.error]#</div></cfif>
<div class="page-heading detail-heading"><p class="eyebrow">Ticket details</p><h1>#encodeForHTML(ticket.subject)#</h1><div class="ticket-tags"><span class="badge status-#lCase(reReplace(ticket.status, '[^A-Za-z]', '', 'all'))#">#encodeForHTML(ticket.status)#</span><span class="urgency urgency-#lCase(ticket.urgency)#"><span aria-hidden="true">●</span> #encodeForHTML(ticket.urgency)# urgency</span><span class="muted">#encodeForHTML(ticket.productArea)#</span></div></div>
<section class="panel detail-panel" aria-labelledby="request-heading">
    <div class="panel-heading"><h2 id="request-heading">Ticket overview</h2><span class="muted small">## #encodeForHTML(left(ticket.id, 8))#</span></div>
    <div class="panel-body">
        <div class="customer"><span class="avatar" aria-hidden="true">#encodeForHTML(left(ticket.customerName, 1))#</span><div><strong>#encodeForHTML(ticket.customerName)#</strong><span>#encodeForHTML(ticket.customerEmail)#</span></div></div>
        <dl class="timestamps"><div><dt>Created (UTC)</dt><dd>#encodeForHTML(replace(left(ticket.createdAt, 19), "T", " "))#</dd></div><div><dt>Updated (UTC)</dt><dd>#encodeForHTML(replace(left(ticket.updatedAt, 19), "T", " "))#</dd></div></dl>
    </div>
    <form class="status-form" method="post" action="actions/updateStatus.cfm">
        <input type="hidden" name="csrfToken" value="#csrfGenerateToken()#"><input type="hidden" name="id" value="#encodeForHTMLAttribute(ticket.id)#">
        <div class="field"><label for="status">Ticket status</label><select id="status" name="status"><cfloop array="#request.tickets.getStatuses()#" index="status"><option value="#encodeForHTMLAttribute(status)#" <cfif ticket.status == status>selected</cfif>>#encodeForHTML(status)#</option></cfloop></select></div>
        <button class="secondary" type="submit">Update status</button>
    </form>
</section>
<section class="panel conversation-panel" id="conversation" aria-labelledby="conversation-heading">
    <div class="panel-heading"><h2 id="conversation-heading">Conversation</h2><span class="muted small">Oldest first</span></div>
    <div class="panel-body">
        <ol class="thread">
            <li class="message message-customer">
                <div class="message-meta"><strong>Customer</strong><span>Original request · <time datetime="#encodeForHTMLAttribute(ticket.createdAt)#">#encodeForHTML(replace(left(ticket.createdAt, 19), "T", " "))# UTC</time></span></div>
                <p class="message-text">#encodeForHTML(ticket.description)#</p>
            </li>
            <cfloop array="#ticket.messages#" index="message">
                <li class="message <cfif message.role == 'support'>message-support<cfelse>message-customer</cfif>">
                    <div class="message-meta"><strong><cfif message.role == "support">Support<cfelse>Customer</cfif></strong><span><cfif message.role == "support">Sent (demo) · </cfif><time datetime="#encodeForHTMLAttribute(message.createdAt)#">#encodeForHTML(replace(left(message.createdAt, 19), "T", " "))# UTC</time></span></div>
                    <p class="message-text">#encodeForHTML(message.text)#</p>
                </li>
            </cfloop>
        </ol>
        <details class="customer-reply" <cfif url.error == "customer">open</cfif>>
            <summary>Record a customer follow-up (demo)</summary>
            <p class="hint">Add the customer's next message to continue the conversation.</p>
            <form method="post" action="actions/addCustomerReply.cfm">
                <input type="hidden" name="csrfToken" value="#csrfGenerateToken()#"><input type="hidden" name="id" value="#encodeForHTMLAttribute(ticket.id)#">
                <div class="field"><label for="customerReply">Customer follow-up</label><textarea id="customerReply" name="message" rows="3" required maxlength="#responseMaxLength#">#encodeForHTML(customerReplyText)#</textarea></div>
                <button type="submit" class="secondary">Add customer reply</button>
            </form>
        </details>
    </div>
</section>
<section class="panel analysis-panel" aria-labelledby="analysis-heading">
    <div class="panel-heading">
        <h2 id="analysis-heading">Ticket analysis</h2>
        <button type="button" id="analyze-ticket" data-url="actions/analyzeTicket.cfm">Analyze ticket</button>
    </div>
    <p id="analysis-status" role="status" class="small"></p>
    <div class="panel-body" id="analysis-result" hidden>
        <div class="analysis-columns">
            <div>
                <h3>Model JSON</h3>
                <pre id="model-json"></pre>
            </div>
            <dl class="analysis-fields">
                <dt>Summary</dt><dd id="analysis-summary"></dd>
                <dt>Suggested product area</dt><dd id="analysis-area"></dd>
                <dt>Invoice number</dt><dd id="analysis-invoice"></dd>
            </dl>
        </div>
        <dl class="analysis-next"><dt>Next step</dt><dd id="analysis-next-step"></dd></dl>
    </div>
</section>
<section class="panel analysis-panel" aria-labelledby="knowledge-heading">
    <div class="panel-heading">
        <h2 id="knowledge-heading">Internal knowledge base</h2>
        <button type="button" id="answer-from-knowledge" data-url="actions/answerFromKnowledge.cfm">Answer from Knowledge Base</button>
    </div>
    <p id="knowledge-status" role="status" class="small"></p>
    <div class="panel-body" id="knowledge-result" hidden>
        <h3>Answer</h3>
        <p class="message-text" id="knowledge-answer"></p>
        <h3>Sources</h3>
        <ul id="knowledge-sources"></ul>
        <p class="hint" id="knowledge-duration"></p>
    </div>
</section>
<section class="panel analysis-panel" id="service-panel" aria-labelledby="service-heading" data-url="actions/draftServiceReply.cfm">
    <div class="panel-heading"><h2 id="service-heading">Check Service Status &amp; Draft Reply</h2></div>
    <div class="panel-body">
        <div class="button-row">
            <button type="button" data-mode="local">Draft with Local Tool</button>
            <button type="button" class="secondary" data-mode="mcp">Draft via MCP</button>
        </div>
        <p class="hint" id="service-status" role="status">Review the generated reply before using it.</p>
        <div id="service-result" hidden>
            <dl class="analysis-fields">
                <dt>Mode</dt><dd id="service-mode"></dd>
                <dt>Tool call</dt><dd><code id="service-call"></code></dd>
                <dt>Tool result</dt><dd><pre id="service-lookup"></pre></dd>
            </dl>
            <dl class="analysis-next"><dt>Draft reply for human review</dt><dd class="message-text" id="service-draft"></dd></dl>
        </div>
    </div>
</section>
<section class="panel response-panel" id="response-panel" aria-labelledby="response-heading">
    <div class="panel-heading"><h2 id="response-heading">Response</h2><span class="assist-label">AI assist available</span></div>
    <div class="panel-body">
        <p class="muted small"><strong>To:</strong> #encodeForHTML(ticket.customerEmail)#</p>
        <form id="response-form" method="post" action="actions/saveResponse.cfm">
            <input type="hidden" name="csrfToken" value="#csrfGenerateToken()#"><input type="hidden" name="id" value="#encodeForHTMLAttribute(ticket.id)#">
            <div class="field"><label for="response">Response to customer</label><textarea id="response" name="response" rows="8" required maxlength="#responseMaxLength#" aria-describedby="response-note" placeholder="Write your response here…">#encodeForHTML(responseText)#</textarea></div>
            <div class="button-row">
                <button type="submit" name="intent" value="save" class="secondary">Save response</button>
                <button type="submit" name="intent" value="send">Send (demo)</button>
                <button type="button" id="generate-draft" class="secondary" data-url="actions/generateDraft.cfm">Generate AI draft</button>
            </div>
            <p class="hint" id="response-feedback" role="status" aria-live="polite"><cfif url.error == "save">#errors.save#<cfelseif url.notice == "sent">Sent (demo). Your reply is in the conversation above.<cfelseif len(ticket.response)>Response saved as a draft.<cfelse>Write the next response, then save or send. AI uses the full conversation above.</cfif></p>
            <p class="review-note" id="response-note">Save keeps an editable draft. Send adds a Support reply to the thread and clears the editor for the next response. No email is delivered.</p>
        </form>
    </div>
</section>
<script src="#request.baseUrl#assets/ticket.js?v=4" defer></script>
</cfoutput>
<cfinclude template="../includes/footer.cfm">
