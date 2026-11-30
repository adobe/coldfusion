<cfscript>
request.tickets.resetToDefaults();
structDelete(session, "responseForm");
structDelete(session, "customerReplyForm");
location(url="../list.cfm?notice=reset", addtoken=false, statuscode=303);
</cfscript>
