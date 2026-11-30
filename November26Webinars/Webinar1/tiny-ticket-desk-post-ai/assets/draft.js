// Only generation uses fetch. Save response and Send remain ordinary form posts.
const responseForm = document.querySelector("#response-form");
const generateButton = document.querySelector("#generate-draft");
const editor = responseForm.elements.response;
const feedback = document.querySelector("#response-feedback");
const buttons = responseForm.querySelectorAll("button");

generateButton.addEventListener("click", async () => {
    if (editor.value.trim() && !confirm("Replace the response text with a new AI draft?")) return;

    editor.readOnly = true;
    buttons.forEach((button) => button.disabled = true);
    responseForm.setAttribute("aria-busy", "true");
    generateButton.textContent = "Generating…";
    feedback.textContent = "Generating a draft…";
    try {
        const result = await fetch(generateButton.dataset.url, {
            method: "POST",
            body: new URLSearchParams({
                id: responseForm.elements.id.value,
                csrfToken: responseForm.elements.csrfToken.value
            })
        });
        if (!result.ok) throw new Error("Draft generation failed.");
        const draft = await result.json();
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
