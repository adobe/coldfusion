// All AI actions use the ticket ID and session token already in the response form.
const responseForm = document.querySelector("#response-form");
const generateButton = document.querySelector("#generate-draft");
const editor = responseForm.elements.response;
const feedback = document.querySelector("#response-feedback");
const buttons = responseForm.querySelectorAll("button");

async function postTicket(url, fields = {}) {
    const result = await fetch(url, {
        method: "POST",
        body: new URLSearchParams({
            id: responseForm.elements.id.value,
            csrfToken: responseForm.elements.csrfToken.value,
            ...fields
        })
    });
    if (!result.ok) {
        if (result.headers.get("content-type")?.includes("application/json")) {
            const data = await result.json();
            throw new Error(data.error || "Ticket request failed.");
        }
        throw new Error("Ticket request failed. Reload the page and try again.");
    }
    return result.json();
}

generateButton.addEventListener("click", async () => {
    if (editor.value.trim() && !confirm("Replace the response text with a new AI draft?")) return;

    editor.readOnly = true;
    buttons.forEach((button) => button.disabled = true);
    responseForm.setAttribute("aria-busy", "true");
    generateButton.textContent = "Generating…";
    feedback.textContent = "Generating a draft…";
    try {
        const draft = await postTicket(generateButton.dataset.url);
        editor.value = draft.response;
        feedback.textContent = "AI draft ready. Review it, then save or send. It has not been saved yet.";
        // Updating the field in place keeps the current page and scroll position.
    } catch (error) {
        feedback.textContent = "We could not generate a draft. Your response is unchanged. Please try again.";
    } finally {
        editor.readOnly = false;
        buttons.forEach((button) => button.disabled = false);
        responseForm.removeAttribute("aria-busy");
        generateButton.textContent = "Generate AI draft";
    }
});

const analyzeButton = document.querySelector("#analyze-ticket");
const analysisStatus = document.querySelector("#analysis-status");
const analysisResult = document.querySelector("#analysis-result");

analyzeButton.addEventListener("click", async () => {
    analyzeButton.disabled = true;
    analysisResult.hidden = true;
    analysisStatus.textContent = "Analyzing ticket…";
    try {
        const result = await postTicket(analyzeButton.dataset.url);
        document.querySelector("#model-json").textContent = result.rawJson;
        document.querySelector("#analysis-summary").textContent = result.analysis.summary;
        document.querySelector("#analysis-area").textContent = result.analysis.productArea;
        document.querySelector("#analysis-invoice").textContent = result.analysis.invoiceNumber || "Not provided";
        document.querySelector("#analysis-next-step").textContent = result.nextStep;
        analysisResult.hidden = false;
        analysisStatus.textContent = "Analysis ready.";
    } catch (error) {
        analysisStatus.textContent = "Couldn't analyze this ticket. Try again.";
    } finally {
        analyzeButton.disabled = false;
    }
});

const knowledgeButton = document.querySelector("#answer-from-knowledge");
const knowledgeStatus = document.querySelector("#knowledge-status");
const knowledgeResult = document.querySelector("#knowledge-result");

knowledgeButton.addEventListener("click", async () => {
    knowledgeButton.disabled = true;
    knowledgeResult.hidden = true;
    knowledgeStatus.textContent = "Searching the internal policies…";
    try {
        const result = await postTicket(knowledgeButton.dataset.url);
        document.querySelector("#knowledge-answer").textContent = result.answer;
        const list = document.querySelector("#knowledge-sources");
        list.replaceChildren();
        for (const source of result.sources) {
            const item = document.createElement("li");
            item.textContent = source.fileName + " — " + source.score.toFixed(2);
            list.append(item);
        }
        if (!result.sources.length) {
            const item = document.createElement("li");
            item.textContent = "No matching policy found.";
            list.append(item);
        }
        document.querySelector("#knowledge-duration").textContent = "RAG response: " + result.durationMs + " ms";
        knowledgeResult.hidden = false;
        knowledgeStatus.textContent = "Answer ready.";
    } catch (error) {
        knowledgeStatus.textContent = error.message || "Couldn't answer from the knowledge base. Try again.";
    } finally {
        knowledgeButton.disabled = false;
    }
});

const servicePanel = document.querySelector("#service-panel");
const serviceButtons = servicePanel.querySelectorAll("button[data-mode]");
const serviceStatus = document.querySelector("#service-status");
const serviceResult = document.querySelector("#service-result");

for (const button of serviceButtons) {
    button.addEventListener("click", async () => {
        serviceButtons.forEach((item) => item.disabled = true);
        serviceResult.hidden = true;
        serviceStatus.textContent = "Checking service status and drafting a reply…";
        try {
            const result = await postTicket(servicePanel.dataset.url, {mode: button.dataset.mode});
            document.querySelector("#service-mode").textContent = result.mode === "mcp" ? "MCP" : "Local CFC";
            document.querySelector("#service-call").textContent = result.toolName
                ? result.toolName + "(" + JSON.stringify(result.arguments) + ")" : "No tool called";
            document.querySelector("#service-lookup").textContent = result.toolName
                ? JSON.stringify(result.toolResult, null, 2) : "No lookup result";
            document.querySelector("#service-draft").textContent = result.draft;
            serviceResult.hidden = false;
            serviceStatus.textContent = "Draft ready for review.";
        } catch (error) {
            serviceStatus.textContent = error.message;
        } finally {
            serviceButtons.forEach((item) => item.disabled = false);
        }
    });
}
