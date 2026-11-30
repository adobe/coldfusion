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
    draft = request.ai.generateTicketReply(ticket);
    // Return text to the editor. Only Save response or Send persists it.
    writeOutput(serializeJSON({response: draft}));
} catch (any error) {
    // Log a safe event, never the prompt, provider response, or exception detail.
    writeLog(file="tiny-ticket-desk", type="error", text="Draft generation failed. Reference: " & createUUID());
    cfheader(statuscode=502);
    writeOutput(serializeJSON({error: "We could not generate a draft. Please try again."}));
}
</cfscript>
