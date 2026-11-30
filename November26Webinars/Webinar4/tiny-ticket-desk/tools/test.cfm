<cfscript>
cfcontent(type="application/json; charset=utf-8", reset=true);
writeOutput(serializeJSON(new ttd4.tools.ServiceStatusTool().getServiceStatus("exports")));
</cfscript>
