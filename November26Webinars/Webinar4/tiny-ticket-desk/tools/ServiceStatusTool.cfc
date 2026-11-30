component output=false {
    /**
     * @hint Look up the current incident status for exports, login (sign-in), or billing.
     * @mcpTool true
     * @mcpDescription Look up the current incident status for exports, login (sign-in), or billing.
     * @service Service identifier. Use exports, login, or billing.
     */
    remote struct function getServiceStatus(required string service) {
        var key = lCase(trim(arguments.service));
        // The native agent returns the final reply without the completed call.
        // Capture only the active demo action or its separate MCP server request.
        var capture = structKeyExists(application, "week4LastLookup") &&
            (cgi.script_name == request.baseUrl & "tickets/actions/draftServiceReply.cfm" ||
             cgi.script_name == request.baseUrl & "mcp/server.cfm");
        if (capture) {
            if (!structIsEmpty(application.week4LastLookup)) {
                application.week4LastLookup.callCount++;
                throw(message="This draft already requested a lookup.");
            }
            application.week4LastLookup = {
                toolName: getFunctionCalledName(), arguments: {service: arguments.service},
                script: cgi.script_name, callCount: 1
            };
        }
        var result = {service: key, status: "unknown", incidentId: "", message: "No status information for this service."};
        if (listFind("exports,login,billing", key)) {
            var statuses = deserializeJSON(fileRead(expandPath("/ttd4/data/service-status.json"), "utf-8"));
            if (structKeyExists(statuses, key)) result = statuses[key];
        }
        if (capture) application.week4LastLookup.toolResult = result;
        return result;
    }
}
