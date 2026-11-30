<cfscript>
cfcontent(type="application/json; charset=utf-8", reset=true);
try {
    statusClient = MCPClient(application.statusMcpConfig);
    discovered = statusClient.listTools();
    if (arrayLen(discovered.tools) != 1) throw(message="Expected one service status tool.");
    call = {name: discovered.tools[1].name, arguments: {service: "exports"}};
    // Keep this independent probe out of a draft's single-user teaching trace.
    lock name="ttd4-status-demo" type="exclusive" timeout=2 {
        lookup = statusClient.callTool(call);
    }
    if (lookup.isError) throw(message="The MCP lookup failed.");
    writeOutput(serializeJSON({tools: discovered.tools, call: call, toolResult: deserializeJSON(lookup.content[1].text)}));
} catch(any e) {
    cfheader(statuscode=502);
    writeOutput(serializeJSON({error: "Could not complete the MCP probe. Run it separately from a draft."}));
} finally {
    if (isDefined("statusClient")) statusClient.close();
}
</cfscript>
