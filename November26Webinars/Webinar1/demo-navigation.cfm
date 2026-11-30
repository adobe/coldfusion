<!--- Shared webinar navigation; both versions use the same ticket data. --->
<cfscript>
if (!structKeyExists(request, "baseUrl")) abort;

demoVersions = [
    {folder: "tiny-ticket-desk-pre-ai", label: "Before AI"},
    {folder: "tiny-ticket-desk-post-ai", label: "With AI"}
];
demoBaseUrl = reReplace(request.baseUrl, "[^/]+/$", "");
demoPage = replace(cgi.script_name, request.baseUrl, "", "one");
if (!arrayFind(["index.cfm", "tickets/new.cfm", "tickets/list.cfm", "tickets/detail.cfm", "tickets/reset.cfm"], demoPage)) {
    demoPage = "index.cfm";
}
demoQuery = "";
if (demoPage == "tickets/detail.cfm") {
    if (structKeyExists(url, "id") && isSimpleValue(url.id) && len(url.id)) {
        demoQuery = "?id=" & encodeForURL(url.id);
    } else {
        demoPage = "tickets/list.cfm";
    }
}
</cfscript>
<cfoutput>
<div class="version-switcher" role="group" aria-label="Compare demo versions">
    <cfloop array="#demoVersions#" index="demoVersion">
        <cfif request.baseUrl == demoBaseUrl & demoVersion.folder & "/">
            <span class="version-current" aria-current="true">#demoVersion.label#</span>
        <cfelse>
            <a href="#encodeForHTMLAttribute(demoBaseUrl & demoVersion.folder & '/' & demoPage & demoQuery)#">#demoVersion.label#</a>
        </cfif>
    </cfloop>
</div>
</cfoutput>
