<cfscript>
try {
    id = request.tickets.create(form);
} catch (TicketValidation error) {
    session.newTicketValues = {};
    fieldLimits = request.tickets.getFieldLimits();
    for (field in fieldLimits) {
        if (structKeyExists(form, field) && isSimpleValue(form[field])) {
            session.newTicketValues[field] = left(form[field], fieldLimits[field]);
        }
    }
    session.newTicketError = error.message;
    location(url="../new.cfm", addtoken=false, statuscode=303);
}
location(url="../detail.cfm?id=" & encodeForURL(id) & "&notice=created", addtoken=false, statuscode=303);
</cfscript>
