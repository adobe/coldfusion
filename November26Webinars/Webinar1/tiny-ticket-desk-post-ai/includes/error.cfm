<cfparam name="request.baseUrl" default="./">
<cfparam name="request.edition" default="Demo">
<cfparam name="request.activePage" default="">
<cfset request.pageTitle = "Request could not be completed">
<cfinclude template="header.cfm">
<section class="panel empty-state">
    <p class="eyebrow">Something needs attention</p>
    <h1>Let’s try that again.</h1>
    <cfoutput><p role="alert">#encodeForHTML(request.errorMessage)#</p>
    <a class="button" href="#request.baseUrl#tickets/list.cfm">Back to ticket queue</a></cfoutput>
</section>
<cfinclude template="footer.cfm">
