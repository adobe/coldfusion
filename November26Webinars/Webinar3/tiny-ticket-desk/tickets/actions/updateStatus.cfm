<cfscript>
param name="form.id" default="";
param name="form.status" default="";
try {
    request.tickets.updateStatus(form.id, form.status);
} catch (TicketValidation error) {
    location(url="../detail.cfm?id=" & encodeForURL(form.id) & "&error=status", addtoken=false, statuscode=303);
} catch (TicketNotFound error) {
    location(url="../detail.cfm?id=" & encodeForURL(form.id), addtoken=false, statuscode=303);
}
location(url="../detail.cfm?id=" & encodeForURL(form.id) & "&notice=status", addtoken=false, statuscode=303);
</cfscript>
