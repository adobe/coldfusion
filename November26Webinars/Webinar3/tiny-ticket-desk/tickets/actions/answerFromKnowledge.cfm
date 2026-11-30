<cfscript>
cfcontent(type="application/json; charset=utf-8", reset=true);
param name="form.id" default="";
ticket = request.tickets.getById(form.id);
if (structIsEmpty(ticket)) {
    cfheader(statuscode=404);
    writeOutput(serializeJSON({error: "This ticket could not be found."}));
    abort;
}
if (!structKeyExists(application, "knowledgeService")) {
    cfheader(statuscode=503);
    writeOutput(serializeJSON({error: "The knowledge base is unavailable. Check the setup in the demo README."}));
    abort;
}
try {
    question = ticket.subject & chr(10) & chr(10) & ticket.description;
    writeOutput(serializeJSON(application.knowledgeService.answer(question)));
} catch (any error) {
    cfheader(statuscode=502);
    writeOutput(serializeJSON({error: "Couldn't answer from the knowledge base. Try again."}));
}
</cfscript>
