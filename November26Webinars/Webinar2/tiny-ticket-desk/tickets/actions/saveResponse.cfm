<cfscript>
param name="form.id" default="";
param name="form.response" default="";
param name="form.intent" default="save";
try {
    request.tickets.saveResponse(form.id, form.response, form.intent == "send");
} catch (TicketValidation error) {
    session.responseForm = {id: form.id, response: form.response};
    location(url="../detail.cfm?id=" & encodeForURL(form.id) & "&error=save##response-panel", addtoken=false, statuscode=303);
} catch (TicketNotFound error) {
    location(url="../detail.cfm?id=" & encodeForURL(form.id), addtoken=false, statuscode=303);
}
notice = form.intent == "send" ? "sent" : "saved";
location(url="../detail.cfm?id=" & encodeForURL(form.id) & "&notice=" & notice & "##response-panel", addtoken=false, statuscode=303);
</cfscript>
