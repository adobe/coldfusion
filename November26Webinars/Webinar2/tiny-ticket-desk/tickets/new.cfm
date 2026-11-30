<cfscript>
request.pageTitle = "New ticket";
request.activePage = "new";
fieldLimits = request.tickets.getFieldLimits();
values = {customerName: "", customerEmail: "", productArea: "", urgency: "Normal", subject: "", description: ""};
errorMessage = "";
if (structKeyExists(session, "newTicketValues")) {
    structAppend(values, session.newTicketValues);
    structDelete(session, "newTicketValues");
}
if (structKeyExists(session, "newTicketError")) {
    errorMessage = session.newTicketError;
    structDelete(session, "newTicketError");
}
</cfscript>
<cfinclude template="../includes/header.cfm">
<div class="page-heading"><p class="eyebrow">Support intake</p><h1>Create a ticket</h1><p>Tell us what’s happening. A little detail goes a long way.</p></div>
<cfoutput>
<cfif len(errorMessage)><div class="notice error" role="alert">#encodeForHTML(errorMessage)#</div></cfif>
<form class="panel ticket-form" method="post" action="actions/create.cfm">
    <input type="hidden" name="csrfToken" value="#csrfGenerateToken()#">
    <p class="form-note">All fields are required.</p>
    <div class="form-grid">
        <div class="field"><label for="customerName">Customer name</label><input id="customerName" name="customerName" autocomplete="name" required maxlength="#fieldLimits.customerName#" value="#encodeForHTMLAttribute(values.customerName)#"></div>
        <div class="field"><label for="customerEmail">Customer email</label><input type="email" id="customerEmail" name="customerEmail" autocomplete="email" required maxlength="#fieldLimits.customerEmail#" value="#encodeForHTMLAttribute(values.customerEmail)#"></div>
        <div class="field"><label for="productArea">Product area</label><select id="productArea" name="productArea" required>
            <option value="">Choose an area</option>
            <cfloop array="#request.tickets.getProductAreas()#" index="area"><option value="#encodeForHTMLAttribute(area)#" <cfif values.productArea == area>selected</cfif>>#encodeForHTML(area)#</option></cfloop>
        </select></div>
        <div class="field"><label for="urgency">Urgency</label><select id="urgency" name="urgency" required>
            <cfloop array="#request.tickets.getUrgencies()#" index="urgency"><option value="#urgency#" <cfif values.urgency == urgency>selected</cfif>>#urgency#</option></cfloop>
        </select></div>
    </div>
    <div class="field"><label for="subject">Subject</label><input id="subject" name="subject" required maxlength="#fieldLimits.subject#" placeholder="A short summary of the issue" value="#encodeForHTMLAttribute(values.subject)#"></div>
    <div class="field"><label for="description">Description</label><textarea id="description" name="description" required maxlength="#fieldLimits.description#" rows="7" placeholder="What happened, and what were you expecting?">#encodeForHTML(values.description)#</textarea><p class="hint">Include useful context or error messages. Leave out passwords and other secrets.</p></div>
    <div class="button-row"><button type="submit">Create ticket</button><a class="text-link" href="list.cfm">Cancel</a></div>
</form>
</cfoutput>
<cfinclude template="../includes/footer.cfm">
