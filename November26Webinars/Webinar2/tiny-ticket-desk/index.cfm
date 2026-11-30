<cfset request.pageTitle = "Home">
<cfinclude template="includes/header.cfm">
<section class="welcome">
    <p class="eyebrow">A little clarity for every request</p>
    <h1>Good support starts<br>with a simple workflow.</h1>
    <p class="lead">Capture a customer’s question, review the details, and keep the next step clear. One ticket at a time.</p>
    <div class="button-row">
        <a class="button" href="tickets/new.cfm">Create a ticket <span aria-hidden="true">+</span></a>
        <a class="button secondary" href="tickets/list.cfm">Review the queue <span aria-hidden="true">→</span></a>
    </div>
</section>
<section class="workflow" aria-label="How it works">
    <article><span class="step">01</span><h2>Capture the question</h2><p>A few clear details give your support team a place to start.</p></article>
    <article><span class="step">02</span><h2>Review the ticket</h2><p>See the request, its urgency, and the customer who needs help.</p></article>
    <article><span class="step">03</span><h2>Respond and follow up</h2><p>Write a response, save it, or try Send (demo). Update the status as work progresses.</p></article>
</section>
<cfinclude template="includes/footer.cfm">
