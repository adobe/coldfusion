<cfscript>
param name="form.id" default="";
param name="form.message" default="";
try {
    request.tickets.addCustomerReply(form.id, form.message);
} catch (TicketValidation error) {
    session.customerReplyForm = {id: form.id, message: form.message};
    location(url="../detail.cfm?id=" & encodeForURL(form.id) & "&error=customer##conversation", addtoken=false, statuscode=303);
} catch (TicketNotFound error) {
    location(url="../detail.cfm?id=" & encodeForURL(form.id), addtoken=false, statuscode=303);
}
location(url="../detail.cfm?id=" & encodeForURL(form.id) & "&notice=customer##conversation", addtoken=false, statuscode=303);
</cfscript>
