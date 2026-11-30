<cfcontent type="text/html; charset=utf-8">
<cfset demoNavigationPath = request.baseUrl & "../demo-navigation.cfm">
<cfset showDemoNavigation = fileExists(expandPath(demoNavigationPath))>
<cfoutput>
<!doctype html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>#encodeForHTML(request.pageTitle)# | Tiny Ticket Desk</title>
    <link rel="stylesheet" href="#request.baseUrl#assets/app.css">
    <cfif showDemoNavigation><link rel="stylesheet" href="#request.baseUrl#../demo-navigation.css"></cfif>
</head>
<body>
<a class="skip-link" href="##main">Skip to content</a>
<header class="site-header">
    <div class="header-inner">
        <a class="brand" href="#request.baseUrl#index.cfm"><span class="brand-icon" aria-hidden="true">T</span> Tiny Ticket Desk</a>
        <cfif showDemoNavigation>
            <cfinclude template="#demoNavigationPath#">
        <cfelse>
            <span class="edition">#request.edition#</span>
        </cfif>
        <nav aria-label="Main navigation">
            <a href="#request.baseUrl#tickets/list.cfm" <cfif request.activePage == "queue">aria-current="page"</cfif>>Ticket queue</a>
            <a href="#request.baseUrl#tickets/new.cfm" <cfif request.activePage == "new">aria-current="page"</cfif>>New ticket <span aria-hidden="true">+</span></a>
        </nav>
    </div>
</header>
<main id="main" class="container">
</cfoutput>
