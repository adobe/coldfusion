// Both AI actions use the ticket ID and session token already in the response form.
const responseForm = document.querySelector("#response-form");
const generateButton = document.querySelector("#generate-draft");
const editor = responseForm.elements.response;
const feedback = document.querySelector("#response-feedback");
const buttons = responseForm.querySelectorAll("button");

async function postTicket(url) {
    const result = await fetch(url, {
        method: "POST",
        body: new URLSearchParams({
            id: responseForm.elements.id.value,
            csrfToken: responseForm.elements.csrfToken.value
        })
    });
    if (!result.ok) throw new Error("Ticket request failed.");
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
