<cfscript>
request.pageTitle = "Ticket queue";
request.activePage = "queue";
tickets = request.tickets.getAll();
</cfscript>
<cfinclude template="../includes/header.cfm">
<cfif structKeyExists(url, "notice") && url.notice == "reset">
    <div class="notice" role="status">Demo reset. Default tickets restored for both versions.</div>
</cfif>
<div class="page-heading heading-row"><div><p class="eyebrow">The next step starts here</p><h1>Ticket queue</h1><p>Every request, newest first.</p></div><div class="button-row"><a class="button secondary" href="reset.cfm">Reset demo</a><a class="button" href="new.cfm">New ticket <span aria-hidden="true">+</span></a></div></div>
<cfoutput>
<div class="panel queue-panel">
    <div class="panel-heading"><h2>All tickets <span class="count">#arrayLen(tickets)#</span></h2><span class="muted">Dates in UTC</span></div>
    <cfif !arrayLen(tickets)>
        <div class="empty-state"><h2>A clear queue.</h2><p>Create your first ticket to get started.</p><a class="button" href="new.cfm">Create a ticket</a></div>
    <cfelse>
        <div class="table-scroll"><table>
            <thead><tr><th scope="col">Ticket / customer</th><th scope="col">Status</th><th scope="col">Urgency</th><th scope="col">Product area</th><th scope="col">Created</th><th scope="col"><span class="sr-only">Open ticket</span></th></tr></thead>
            <tbody><cfloop array="#tickets#" index="ticket"><tr>
                <td class="subject-cell"><a href="detail.cfm?id=#encodeForURL(ticket.id)#">#encodeForHTML(ticket.subject)#</a><span class="customer-name">#encodeForHTML(ticket.customerName)#</span></td>
                <td><span class="badge status-#lCase(reReplace(ticket.status, '[^A-Za-z]', '', 'all'))#">#encodeForHTML(ticket.status)#</span></td>
                <td><span class="urgency urgency-#lCase(ticket.urgency)#"><span aria-hidden="true">●</span> #encodeForHTML(ticket.urgency)#</span></td>
                <td>#encodeForHTML(ticket.productArea)#</td>
                <td class="date-cell">#encodeForHTML(left(ticket.createdAt, 10))#</td>
                <td><a class="open-link" href="detail.cfm?id=#encodeForURL(ticket.id)#" aria-label="Open ticket: #encodeForHTMLAttribute(ticket.subject)#">→</a></td>
            </tr></cfloop></tbody>
        </table></div>
    </cfif>
</div>
</cfoutput>
<cfinclude template="../includes/footer.cfm">
