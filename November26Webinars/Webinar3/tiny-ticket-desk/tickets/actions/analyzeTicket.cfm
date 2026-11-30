<cfscript>
cfcontent(type="application/json; charset=utf-8", reset=true);
param name="form.id" default="";
ticket = request.tickets.getById(form.id);
if (structIsEmpty(ticket)) {
    cfheader(statuscode=404);
    writeOutput(serializeJSON({error: "This ticket could not be found."}));
    abort;
}
try {
    result = request.ai.analyzeTicket(ticket, request.tickets.getProductAreas());
    writeOutput(serializeJSON(result));
} catch (any error) {
    writeLog(file="tiny-ticket-desk", type="error", text="Ticket analysis failed. Reference: " & createUUID());
    cfheader(statuscode=502);
    writeOutput(serializeJSON({error: "Couldn't analyze this ticket. Try again."}));
}
</cfscript>
