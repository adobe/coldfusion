component output="false" {
    public any function init(required string provider, required string modelName, required string baseUrl, required string apiKey, required string knowledgePath) {
        var chat = ChatModel({
            provider: arguments.provider,
            modelName: arguments.modelName,
            baseUrl: arguments.baseUrl,
            apiKey: arguments.apiKey
        });
        var store = VectorStore({
            provider: "INMEMORY",
            embeddingModel: {
                provider: arguments.provider,
                modelName: "text-embedding-3-small",
                apiKey: arguments.apiKey
            }
        });
        variables.rag = SimpleRAG(arguments.knowledgePath, chat, {
            vectorStore: store,
            chunkSize: 700, chunkOverlap: 50,
            maxResults: 3, minScore: 0.75
        });
        var indexStats = variables.rag.ingest();
        if (!indexStats.segmentsIngested || indexStats.segmentsFailed) {
            throw(message="ColdFusion could not index the knowledge documents.");
        }
        return this;
    }

    public struct function answer(required string question) {
        var prompt = "Write a short reply to the customer using only the internal policies. " &
            "Use ordinary sentences without headings, lists or JSON. " &
            "If no policy covers this ticket, reply only: This information is unavailable in the internal knowledge base. " &
            "Otherwise state the rule under the applicable heading, compare the ticket facts to it, " &
            "then give the decision and the next step supported by that policy." &
            chr(10) & chr(10) & arguments.question;
        var started = getTickCount();
        var result = variables.rag.ask(prompt);
        var sources = [];
        for (var chunk in (result.metadata.sources ?: [])) {
            arrayAppend(sources, {fileName: chunk.metadata.fileName, score: chunk.score});
        }
        return {answer: result.message, sources: sources, durationMs: getTickCount() - started};
    }
}
