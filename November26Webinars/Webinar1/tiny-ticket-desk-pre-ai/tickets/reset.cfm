<cfscript>
request.pageTitle = "Reset demo";
request.activePage = "queue";
</cfscript>
<cfinclude template="../includes/header.cfm">
<div class="page-heading"><p class="eyebrow">Ready for another walkthrough</p><h1>Reset demo?</h1></div>
<section class="panel detail-panel">
    <div class="panel-body">
        <p>This restores the default tickets for <strong>both Before AI and With AI</strong>.</p>
        <p>Added tickets, status changes, saved drafts, and conversation replies will be replaced with the starting data.</p>
        <cfoutput>
        <form method="post" action="actions/reset.cfm">
            <input type="hidden" name="csrfToken" value="#csrfGenerateToken()#">
            <div class="button-row">
                <button type="submit">Reset all tickets</button>
                <a class="button secondary" href="list.cfm">Cancel</a>
            </div>
        </form>
        </cfoutput>
    </div>
</section>
<cfinclude template="../includes/footer.cfm">
