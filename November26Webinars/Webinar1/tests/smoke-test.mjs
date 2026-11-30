// Run with Node 22+ while ColdFusion is running. Only disposable copies are changed.
import assert from "node:assert/strict";
import { cpSync, mkdtempSync, readFileSync, realpathSync, rmSync, writeFileSync } from "node:fs";
import { createServer } from "node:http";
import { basename, dirname, join, resolve, sep } from "node:path";
import { fileURLToPath } from "node:url";

const workspace = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const baseUrl = (process.argv.slice(2).find((arg) => !arg.startsWith("--")) || "http://localhost:8500/November2026Webinars/Webinar1").replace(/\/$/, "");
const testLiveModel = process.argv.includes("--live");
const runDirectory = mkdtempSync(join(workspace, ".ticket-desk-smoke-"));
const runUrl = `${baseUrl}/${basename(runDirectory)}`;
let checks = 0;
function check(condition, message) {
    assert.ok(condition, message);
    console.log(`PASS ${message}`);
    checks++;
}

function client(app) {
    const cookies = new Map();
    return async (path, fields) => {
        const response = await fetch(`${runUrl}/tiny-ticket-desk-${app}/${path}`, {
            method: fields ? "POST" : "GET",
            body: fields ? new URLSearchParams(fields) : undefined,
            headers: { cookie: [...cookies].map(([key, value]) => `${key}=${value}`).join("; ") },
            redirect: "manual",
            signal: AbortSignal.timeout(90000)
        });
        for (const cookie of response.headers.getSetCookie()) {
            const [key, ...value] = cookie.split(";")[0].split("=");
            cookies.set(key, value.join("="));
        }
        const html = await response.text();
        return { status: response.status, location: response.headers.get("location"), html, json: response.headers.get("content-type")?.includes("application/json") ? JSON.parse(html) : null };
    };
}
const tokenFrom = (html) => html.match(/name="csrfToken" value="([^"]+)"/)?.[1];
const maxLengthFrom = (html, field) => Number(html.match(new RegExp(`name="${field}"[^>]*maxlength="(\\d+)"`))?.[1]);
const decodeNumericEntities = (html) => html.replace(/&#x([0-9a-f]+);/gi, (_, value) => String.fromCodePoint(parseInt(value, 16))).replace(/&#(\d+);/g, (_, value) => String.fromCodePoint(Number(value)));
const readTickets = () => JSON.parse(readFileSync(join(runDirectory, "data/tickets.json"), "utf8"));
const resetTickets = () => cpSync(join(runDirectory, "data/tickets.seed.json"), join(runDirectory, "data/tickets.json"));
const appSource = readFileSync(join(workspace, "tiny-ticket-desk-post-ai/Application.cfc"), "utf8");
function configure(base, modelName) {
    // Start from the real configuration; override only the setting under test.
    let source = appSource;
    if (base !== undefined) {
        source = source.replace(/variables\.aiBaseUrl\s*=\s*"[^"]*"/, () => `variables.aiBaseUrl = "${base}"`);
        // Never send the project's real key to a mock provider.
        source = source.replace(/variables\.aiApiKeyFile\s*=[^;]*;/, () => `variables.aiApiKeyFile = "${join(runDirectory, "fake-key.txt").replaceAll("\\", "/")}";`);
    }
    if (modelName !== undefined) {
        source = source.replace(/variables\.aiModel\s*=\s*"[^"]*"/, () => `variables.aiModel = "${modelName}"`);
    }
    writeFileSync(join(runDirectory, "tiny-ticket-desk-post-ai/Application.cfc"), source);
}

// The native CF ChatModel client talks to a fake OpenAI server for repeatable checks.
let lastPrompt = "";
let lastPath = "";
let usedFakeKey = false;
let modelReply = "Thanks for the details. Could you share the exact message you see?";
let modelFails = false;
const fakeModel = createServer(async (request, response) => {
    let body = "";
    for await (const chunk of request) body += chunk;
    lastPrompt = body;
    lastPath = request.url;
    usedFakeKey = request.headers.authorization === "Bearer fake-test-key";
    response.writeHead(modelFails ? 500 : 200, { "content-type": "application/json" });
    response.end(JSON.stringify(modelFails ? { error: "Test provider unavailable" } : {
        id: "chatcmpl-test", object: "chat.completion", created: Math.floor(Date.now() / 1000),
        model: JSON.parse(body).model,
        choices: [{ index: 0, message: { role: "assistant", content: modelReply }, finish_reason: "stop" }],
        usage: { prompt_tokens: 50, completion_tokens: 20, total_tokens: 70 }
    }));
});

try {
    await new Promise((resolve) => fakeModel.listen(0, "127.0.0.1", resolve));
    const fakeUrl = `http://127.0.0.1:${fakeModel.address().port}/v1`;
    cpSync(join(workspace, "data"), join(runDirectory, "data"), { recursive: true });
    for (const file of ["demo-navigation.cfm", "demo-navigation.css"]) cpSync(join(workspace, file), join(runDirectory, file));
    writeFileSync(join(runDirectory, "fake-key.txt"), "fake-test-key");
    for (const edition of ["pre-ai", "post-ai"]) {
        cpSync(join(workspace, `tiny-ticket-desk-${edition}`), join(runDirectory, `tiny-ticket-desk-${edition}`), { recursive: true });
    }

    for (const app of ["pre-ai", "post-ai"]) {
        resetTickets();
        const request = client(app);
        for (const path of ["index.cfm", "tickets/new.cfm", "tickets/list.cfm"]) {
            check((await request(path)).status === 200, `${app}: ${path} loads`);
        }
        const form = await request("tickets/new.cfm");
        const csrfToken = tokenFrom(form.html);
        check(Boolean(csrfToken), `${app}: session token is present`);
        const subjectLimit = maxLengthFrom(form.html, "subject");
        check(Number.isInteger(subjectLimit) && subjectLimit > 0, `${app}: form exposes its subject limit`);
        const fields = { csrfToken, customerName: "Test Customer", customerEmail: "private-test@example.invalid", productArea: "Billing", urgency: "Normal", subject: 'Test <script>alert("x")</script>', description: "Invoice total differs from the quote. Please check the support hours." };
        check((await request("tickets/actions/create.cfm")).status === 405, `${app}: GET cannot create a ticket`);
        check((await request("tickets/actions/create.cfm", { ...fields, csrfToken: "invalid" })).status === 403, `${app}: invalid token is rejected`);
        for (const invalid of [{ customerEmail: "not-an-email" }, { customerName: " " }, { urgency: "Unknown" }, { productArea: "Unknown" }, { subject: "x".repeat(subjectLimit + 1) }]) {
            const result = await request("tickets/actions/create.cfm", { ...fields, ...invalid });
            check(result.status === 303 && result.location.endsWith("new.cfm") && readTickets(app).length === 4, `${app}: rejects invalid ${Object.keys(invalid)[0]}`);
        }
        const invalidForm = await request("tickets/new.cfm");
        check(invalidForm.html.includes("private-test") && invalidForm.html.includes('role="alert"'), `${app}: invalid form retains values and shows error`);
        const created = await request("tickets/actions/create.cfm", fields);
        check(created.status === 303 && created.location.includes("notice=created"), `${app}: create redirects to ticket`);
        const ticket = readTickets(app).find((item) => item.customerEmail === fields.customerEmail);
        check(ticket && ticket.status === "New" && /Z$/.test(ticket.createdAt) && ticket.messages.length === 0, `${app}: new ticket persists with UTC date, New status, and no replies`);
        const detail = await request(`tickets/detail.cfm?id=${ticket.id}`);
        check(detail.status === 200 && !detail.html.includes(fields.subject) && detail.html.includes("&lt;script&gt;"), `${app}: customer text is escaped`);
        const queue = await request("tickets/list.cfm");
        check(queue.html.indexOf(ticket.id) < queue.html.indexOf("724F7650"), `${app}: new ticket is first in queue`);
        check((await request("tickets/detail.cfm?id=missing")).status === 404, `${app}: missing ticket returns friendly 404`);
        await request("tickets/actions/updateStatus.cfm", { csrfToken, id: ticket.id, status: "Not a status" });
        check(readTickets(app).find((item) => item.id === ticket.id).status === "New", `${app}: invalid status leaves ticket unchanged`);
        for (const status of ["In Review", "Waiting on Customer", "Resolved"]) {
            await request("tickets/actions/updateStatus.cfm", { csrfToken, id: ticket.id, status });
            check(readTickets(app).find((item) => item.id === ticket.id).status === status, `${app}: persists status ${status}`);
        }
        check((await client(app)(`tickets/detail.cfm?id=${ticket.id}`)).html.includes("Resolved"), `${app}: a new session sees persisted changes`);

        // Parallel writes exercise the named file lock, rather than just serial happy paths.
        const writes = await Promise.all(Array.from({ length: 6 }, (_, i) => request("tickets/actions/create.cfm", { ...fields, subject: `Concurrent request ${i}` })));
        check(writes.every((item) => item.status === 303) && readTickets(app).length === 11, `${app}: concurrent creates preserve every ticket`);
        const savedTicket = () => readTickets().find((item) => item.id === ticket.id);
        const saveResponse = (response, intent = "save") => request("tickets/actions/saveResponse.cfm", {csrfToken, id: ticket.id, response, intent});
        const responseLimit = maxLengthFrom(detail.html, "response");
        check(responseLimit > 0 && detail.html.includes("Send (demo)"), `${app}: response editor and mock Send are available immediately`);
        check((await request("tickets/actions/saveResponse.cfm")).status === 405, `${app}: GET cannot save or send a response`);
        check((await request("tickets/actions/saveResponse.cfm", {csrfToken:"invalid", id:ticket.id, response:"Test", intent:"send"})).status === 403, `${app}: mock Send requires a valid form token`);
        const manual = "Thanks for reaching out. Could you share your quote number?";
        check((await saveResponse(manual)).location.includes("notice=saved") && savedTicket().response === manual && savedTicket().messages.length === 0, `${app}: manually typed response saves as a draft outside the thread`);
        check(decodeNumericEntities((await client(app)(`tickets/detail.cfm?id=${ticket.id}`)).html).includes(manual), `${app}: manual response survives a new session`);
        const sentText = "Reviewed response, including an edit made just before Send.";
        const sent = await saveResponse(sentText, "send");
        const sentMessage = savedTicket().messages[0];
        check(sent.location.includes("notice=sent") && savedTicket().response === "" && sentMessage.role === "support" && sentMessage.text === sentText && /Z$/.test(sentMessage.createdAt) && savedTicket().status === "Resolved", `${app}: mock Send appends a Support reply with timestamp and clears the editor without changing status`);
        check((await request(`tickets/detail.cfm?id=${ticket.id}`)).html.includes("Sent (demo)"), `${app}: sent confirmation is shown`);
        await saveResponse(manual);
        check(savedTicket().response === manual && savedTicket().messages.length === 1 && savedTicket().messages[0].text === sentText, `${app}: saving a new draft preserves the sent reply`);
        await saveResponse(" ");
        check(savedTicket().response === manual, `${app}: empty response cannot overwrite saved text`);
        const tooLong = await saveResponse("x".repeat(responseLimit + 1), "send");
        check(tooLong.location.includes("error=save") && savedTicket().response === manual && savedTicket().messages.length === 1, `${app}: invalid response cannot be added to the thread`);
        const errorPage = await request(`tickets/detail.cfm?id=${ticket.id}&error=save`);
        check(errorPage.html.includes(responseLimit.toLocaleString("en-US") + " characters") && errorPage.html.includes("x".repeat(responseLimit + 1)), `${app}: validation shows the limit and retains entered text`);

        const customerReply = 'The quote number is Q-123. <script>alert("reply")</script>\nI was charged twice.';
        const addCustomer = (message, extra = {}) => request("tickets/actions/addCustomerReply.cfm", {csrfToken, id:ticket.id, message, ...extra});
        const beforeCustomer = JSON.stringify(savedTicket());
        check((await request("tickets/actions/addCustomerReply.cfm")).status === 405 && (await addCustomer(customerReply, {csrfToken:"invalid"})).status === 403 && JSON.stringify(savedTicket()) === beforeCustomer, `${app}: customer replies require POST and a valid form token`);
        for (const invalid of [" ", "x".repeat(responseLimit + 1)]) {
            check((await addCustomer(invalid)).location.includes("error=customer") && JSON.stringify(savedTicket()) === beforeCustomer, `${app}: invalid customer reply leaves the ticket unchanged`);
        }
        const customerError = await request(`tickets/detail.cfm?id=${ticket.id}&error=customer`);
        check(customerError.status === 200 && customerError.html.includes('class="customer-reply" open') && customerError.html.includes("x".repeat(responseLimit + 1)), `${app}: customer validation retains text and opens the follow-up form`);
        const customerAdded = await addCustomer(customerReply, {role:"support"});
        const customerMessage = savedTicket().messages[1];
        check(customerAdded.status === 303 && customerAdded.location.includes("notice=customer") && customerMessage.role === "customer" && customerMessage.text === customerReply && /Z$/.test(customerMessage.createdAt) && savedTicket().response === manual && savedTicket().status === "Resolved", `${app}: customer follow-up is labeled by the server and preserves the draft and status`);
        const threadPage = await client(app)(`tickets/detail.cfm?id=${ticket.id}`);
        const thread = decodeNumericEntities(threadPage.html);
        check(threadPage.status === 200 && thread.includes("&lt;script&gt;") && !thread.includes(customerReply) && thread.indexOf(fields.description) < thread.indexOf(sentText) && thread.indexOf(sentText) < thread.indexOf("The quote number is Q-123") && thread.includes("<strong>Support</strong>") && thread.includes("<strong>Customer</strong>"), `${app}: new session displays escaped Customer and Support messages in order`);
        check((await addCustomer("Missing ticket reply", {id:"missing"})).status === 303 && readTickets().length === 11, `${app}: customer reply cannot create a missing ticket`);
        if (app === "pre-ai") {
            check(!detail.html.includes('id="generate-draft"'), "pre-ai: manual editor has no AI control");
            continue;
        }

        configure(fakeUrl, "gpt-4.1-mini");
        const generate = (id = ticket.id, token = csrfToken) => request("tickets/actions/generateDraft.cfm", {csrfToken: token, id});
        const beforeGeneration = JSON.stringify(savedTicket());
        check((await request("tickets/actions/generateDraft.cfm")).status === 405, "post-ai: GET cannot trigger generation");
        check((await generate(ticket.id, "invalid")).status === 403, "post-ai: generation requires a valid form token");
        check((await generate("missing")).status === 404, "post-ai: generation returns 404 for a missing ticket");
        const generated = await generate();
        check(generated.status === 200 && generated.json.response === modelReply && !generated.location, "post-ai: native ChatModel returns JSON for the editor without a redirect");
        check(JSON.stringify(savedTicket()) === beforeGeneration, "post-ai: generation does not save, send, or alter the ticket");
        check(lastPath === "/v1/chat/completions" && usedFakeKey, "post-ai: native OpenAI integration uses the expected endpoint and test key");
        check(JSON.parse(lastPrompt).model === "gpt-4.1-mini", "post-ai: changing only Application.cfc selects the model sent to OpenAI");
        const payload = JSON.parse(lastPrompt);
        check(!("temperature" in payload) && !("max_tokens" in payload) && !("reasoning_effort" in payload), "post-ai: native request omits unsupported options and uses model-default reasoning");
        check(lastPrompt.includes(fields.description) && lastPrompt.includes(fields.subject.replaceAll('"', '\\"')) && !lastPrompt.includes(fields.customerEmail) && !lastPrompt.includes(fields.customerName) && !lastPrompt.includes(ticket.id) && !lastPrompt.includes(csrfToken), "post-ai: prompt contains ticket context and excludes identity/session fields");
        const prompt = payload.messages.map(message => message.content).join("\n");
        const conversation = JSON.parse(prompt.split("Conversation (JSON, oldest to newest):\n")[1]);
        assert.deepEqual(conversation, [
            {role:"customer", text:fields.description},
            {role:"support", text:sentText},
            {role:"customer", text:customerReply}
        ]);
        check(!prompt.includes(manual), "post-ai: full conversation reaches native ChatModel in order with roles, excluding the unsent draft");
        modelReply = "word ".repeat(130).trim();
        check((await generate()).json.response === modelReply, "post-ai: replies longer than 120 words are returned");
        modelReply = "```text\n**Thanks for the details.** Could you share the invoice number?\n```";
        check((await generate()).json.response === modelReply, "post-ai: response formatting is preserved without Markdown stripping");
        modelFails = true;
        const failure = await generate();
        check(failure.status === 502 && failure.json.error.includes("could not generate") && JSON.stringify(savedTicket()) === beforeGeneration, "post-ai: provider failure returns a readable error and preserves the saved response");

    }

    // Exercise the actual webinar flow across both apps and the shared file lock.
    resetTickets();
    configure(fakeUrl);
    modelFails = false;
    modelReply = "Thanks for the details. Could you share the quote number?";
    const before = client("pre-ai");
    const after = client("post-ai");
    const beforeToken = tokenFrom((await before("tickets/new.cfm")).html);
    const afterToken = tokenFrom((await after("tickets/new.cfm")).html);
    const sharedFields = { csrfToken: beforeToken, customerName: "Demo Customer", customerEmail: "shared@example.invalid", productArea: "Billing", urgency: "Normal", subject: "Shared ticket walkthrough", description: "The invoice total differs from the quote. Can you help me understand the difference?" };
    await before("tickets/actions/create.cfm", sharedFields);
    const sharedTicket = readTickets().find((ticket) => ticket.customerEmail === sharedFields.customerEmail);
    const sharedSaved = () => readTickets().find((ticket) => ticket.id === sharedTicket.id);
    const beforePage = await before(`tickets/detail.cfm?id=${sharedTicket.id}`);
    const switchLink = beforePage.html.match(/href="([^"]+)"[^>]*>With AI<\/a>/)?.[1];
    const target = new URL(decodeNumericEntities(switchLink), baseUrl);
    check(target.pathname.endsWith("tiny-ticket-desk-post-ai/tickets/detail.cfm") && target.searchParams.get("id") === sharedTicket.id, "shared: switcher links to the same newly created ticket");
    const afterPage = await after(`tickets/detail.cfm${target.search}`);
    check(afterPage.status === 200 && afterPage.html.includes(sharedFields.subject) && afterPage.html.includes('id="generate-draft"'), "shared: pre-AI ticket opens in the AI version");
    const generateShared = () => after("tickets/actions/generateDraft.cfm", { csrfToken: afterToken, id: sharedTicket.id });
    const sharedGenerated = await generateShared();
    check(sharedGenerated.status === 200 && sharedGenerated.json.response === modelReply && sharedSaved().response === "", "shared: AI generates a response for the pre-AI ticket without saving");
    await after("tickets/actions/saveResponse.cfm", {csrfToken: afterToken, id: sharedTicket.id, response: sharedGenerated.json.response, intent: "send"});
    check(sharedSaved().response === "" && sharedSaved().messages[0].role === "support" && sharedSaved().messages[0].text === modelReply, "shared: AI response can be sent into the thread through the mock action");
    check(decodeNumericEntities((await before(`tickets/detail.cfm?id=${sharedTicket.id}`)).html).includes(modelReply), "shared: before-AI version displays the same response");
    const sharedMessages = JSON.stringify(sharedSaved().messages);
    await before("tickets/actions/updateStatus.cfm", { csrfToken: beforeToken, id: sharedTicket.id, status: "In Review" });
    check(JSON.stringify(sharedSaved().messages) === sharedMessages && sharedSaved().status === "In Review", "shared: pre-AI status changes preserve the conversation");
    check(decodeNumericEntities((await after(`tickets/detail.cfm?id=${sharedTicket.id}`)).html).includes('value="In Review" selected'), "shared: AI version sees the pre-AI status update");
    const simultaneous = await Promise.all(Array.from({ length: 8 }, (_, i) => {
        const send = i % 2 ? after : before;
        return send("tickets/actions/create.cfm", { ...sharedFields, csrfToken: i % 2 ? afterToken : beforeToken, subject: `Across both versions ${i}` });
    }));
    check(simultaneous.every((item) => item.status === 303) && readTickets().length === 13, "shared: concurrent writes from both apps preserve every ticket");
    check(!(await before(`tickets/detail.cfm?id=${sharedTicket.id}`)).html.includes('id="generate-draft"'), "shared: baseline still has no AI controls");

    await before("tickets/actions/addCustomerReply.cfm", {csrfToken:beforeToken, id:sharedTicket.id, message:"My quote number is Q-123. It was for $50, but the invoice says $75."});
    await before("tickets/actions/saveResponse.cfm", {csrfToken:beforeToken, id:sharedTicket.id, response:"Can you confirm whether the invoice has an additional line item?", intent:"send"});
    await after("tickets/actions/addCustomerReply.cfm", {csrfToken:afterToken, id:sharedTicket.id, message:"Yes, there is a $25 setup fee that was not on the quote. Can you explain it?"});
    const unrelatedId = readTickets().find(ticket => ticket.id !== sharedTicket.id).id;
    await before("tickets/actions/addCustomerReply.cfm", {csrfToken:beforeToken, id:unrelatedId, message:"UNRELATED TICKET MESSAGE"});
    const conversationBeforeDraft = JSON.stringify(sharedSaved());
    const nextDraft = await generateShared();
    const nextPrompt = JSON.parse(lastPrompt).messages.map(message => message.content).join("\n");
    const nextConversation = JSON.parse(nextPrompt.split("Conversation (JSON, oldest to newest):\n")[1]);
    assert.deepEqual(nextConversation, [{role:"customer", text:sharedFields.description}, ...sharedSaved().messages.map(({role, text}) => ({role, text}))]);
    check(nextDraft.status === 200 && nextConversation.length === 5 && !nextPrompt.includes("UNRELATED TICKET MESSAGE") && JSON.stringify(sharedSaved()) === conversationBeforeDraft, "shared: next draft uses every Customer and Support reply from both apps, and only this ticket");

    if (testLiveModel) {
        configure();
        const started = Date.now();
        const live = await generateShared();
        check(live.status === 200 && live.json.response.length > 0, "live: native ChatModel returns a reply for the response editor");
        await after("tickets/actions/saveResponse.cfm", {csrfToken: afterToken, id: sharedTicket.id, response: live.json.response, intent: "send"});
        check(sharedSaved().response === "" && sharedSaved().messages.at(-1).text === live.json.response.trim() && sharedSaved().messages.at(-1).role === "support" && sharedSaved().status === "In Review", "live: mock Send appends the reply without changing ticket status");
        console.log(`Live native model call: ${((Date.now() - started) / 1000).toFixed(1)} seconds.`);
    }

    const previousCount = sharedSaved().messages.length;
    const concurrentReplies = await Promise.all(Array.from({length:6}, (_, i) => {
        const request = i % 2 ? after : before;
        return request("tickets/actions/addCustomerReply.cfm", {csrfToken:i % 2 ? afterToken : beforeToken, id:sharedTicket.id, message:`Concurrent follow-up ${i}`});
    }));
    check(concurrentReplies.every(reply => reply.status === 303) && sharedSaved().messages.length === previousCount + 6 && new Set(sharedSaved().messages.slice(previousCount).map(message => message.text)).size === 6, "shared: concurrent replies from both apps append without losing messages");
    // Reset from either version must restore the shared seed without changing it.
    const seedPath = join(runDirectory, "data/tickets.seed.json");
    const seedText = readFileSync(seedPath, "utf8");
    for (const [app, request, csrfToken, other] of [["pre-ai", before, beforeToken, after], ["post-ai", after, afterToken, before]]) {
        const seedId = JSON.parse(seedText)[0].id;
        await request("tickets/actions/create.cfm", {...sharedFields, csrfToken, subject: "Remove this ticket on reset"});
        await request("tickets/actions/updateStatus.cfm", {csrfToken, id:seedId, status:"Resolved"});
        await request("tickets/actions/saveResponse.cfm", {csrfToken, id:seedId, response:"Response to clear", intent:"send"});
        const changedTickets = JSON.stringify(readTickets());
        const confirmation = await request("tickets/reset.cfm");
        check(confirmation.status === 200 && confirmation.html.includes("Reset all tickets") && confirmation.html.includes("both Before AI and With AI"), `${app}: reset confirmation explains the shared effect`);
        const queueBeforeReset = await request("tickets/list.cfm");
        check(queueBeforeReset.html.includes('href="reset.cfm"') && JSON.stringify(readTickets()) === changedTickets, `${app}: opening or cancelling reset leaves tickets unchanged`);
        check((await request("tickets/actions/reset.cfm")).status === 405 && JSON.stringify(readTickets()) === changedTickets, `${app}: GET cannot reset tickets`);
        check((await request("tickets/actions/reset.cfm", {csrfToken:"invalid"})).status === 403 && JSON.stringify(readTickets()) === changedTickets, `${app}: reset requires a valid form token`);
        const reset = await request("tickets/actions/reset.cfm", {csrfToken:tokenFrom(confirmation.html)});
        check(reset.status === 303 && reset.location.includes("notice=reset"), `${app}: reset redirects to the queue with confirmation`);
        assert.deepEqual(readTickets(), JSON.parse(seedText));
        check(readFileSync(seedPath,"utf8") === seedText, `${app}: reset restores every default field and preserves the seed file`);
        const otherQueue = await other("tickets/list.cfm");
        check(otherQueue.status === 200 && !otherQueue.html.includes("Remove this ticket on reset") && readTickets().every(ticket => ticket.status === "New" && !ticket.response && ticket.messages.length === 0), `${app}: the other version immediately sees defaults with no drafts or conversation replies`);
    }
    console.log(`\n${checks} checks passed. Original demo data was not changed.`);
} finally {
    fakeModel.closeAllConnections();
    await new Promise((resolve) => fakeModel.close(resolve));
    // Verify the absolute target is the temporary directory we created in this workspace.
    const verified = realpathSync(runDirectory);
    if (!verified.startsWith(realpathSync(workspace) + sep) || !basename(verified).startsWith(".ticket-desk-smoke-")) {
        throw new Error("Refusing to remove a directory outside the test workspace.");
    }
    if (process.argv.includes("--keep")) {
        console.log(`Browser check: ${runUrl}/tiny-ticket-desk-post-ai/tickets/detail.cfm?id=724F7650-028A-4CF4-B7B7B7A1E73C1001`);
    } else {
        rmSync(verified, { recursive: true, force: true });
    }
}
