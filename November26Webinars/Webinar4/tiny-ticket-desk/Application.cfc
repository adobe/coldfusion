component output="false" {
    this.name = "Webinar4TicketDesk_" & hash(getDirectoryFromPath(getCurrentTemplatePath()));
    this.mappings["/ttd4"] = getDirectoryFromPath(getCurrentTemplatePath());
    this.useJavaAsRegexEngine = true; // Native REFind supports Unicode identifier boundaries.
    this.sessionManagement = true;
    this.sessionTimeout = createTimeSpan(0, 2, 0, 0);
    this.scriptProtect = "none"; // Escape output where it is displayed instead.
    this.serialization.preserveCaseForStructKey = true;

    variables.aiProvider = "openai";
    variables.aiModel = "gpt-5.4-mini";
    variables.aiBaseUrl = "https://api.openai.com/v1";
    // Outside the web root: the key cannot be downloaded through the browser.
    variables.aiApiKeyFile = expandPath("/../secrets/tiny-ticket-desk/apikey.txt");

    public boolean function onApplicationStart() {
        application.statusMcpServer = MCPServer({
            serverInfo: {name: "tiny-ticket-desk-service-status", version: "1.0.0"},
            capabilities: {tools: true},
            tools: [{cfc: "ttd4.tools.ServiceStatusTool"}]
        });
        application.statusMcpConfig = {
            transport: {type: "http", url: "http://127.0.0.1:8500/November2026Webinars/Webinar4/tiny-ticket-desk/mcp/server.cfm"},
            clientInfo: {name: "tiny-ticket-desk-client", version: "1.0.0"},
            initializationTimeout: 10, requestTimeout: 10
        };
        if (variables.aiProvider == "openai") {
            try {
                application.knowledgeService = new components.KnowledgeService(
                    modelName = variables.aiModel,
                    provider = variables.aiProvider,
                    baseUrl = variables.aiBaseUrl,
                    apiKey = trim(fileRead(variables.aiApiKeyFile, "utf-8")),
                    knowledgePath = getDirectoryFromPath(getCurrentTemplatePath()) & "knowledge"
                );
            } catch (any error) {
                writeLog(file="tiny-ticket-desk", type="error", text="Webinar 4 knowledge base could not initialize. Check the key, document access paths and AI package.");
            }
        }
        return true;
    }

    public boolean function onRequestStart(required string targetPage) {
        setting showDebugOutput=false;
        if (!listFind("127.0.0.1,::1,0:0:0:0:0:0:0:1", cgi.remote_addr) ||
            !reFindNoCase("^(localhost|127\.0\.0\.1|\[::1\])(:8500)?$", cgi.http_host)) {
            cfheader(statuscode=403);
            return false;
        }
        setting requestTimeout=90;

        request.baseUrl = "/November2026Webinars/Webinar4/tiny-ticket-desk/";
        if (cgi.script_name == request.baseUrl & "mcp/server.cfm") return true;
        request.ai = new components.AIService(
            provider = variables.aiProvider,
            modelName = variables.aiModel,
            baseUrl = variables.aiBaseUrl,
            apiKeyFile = variables.aiApiKeyFile
        );
        request.pageTitle = "Tiny Ticket Desk";
        request.activePage = "";
        request.tickets = new components.TicketService(
            expandPath("/ttd4/../data/tickets.json")
        );

        // All changes use POST and a session token. Pages remain ordinary GETs.
        if (findNoCase("/tickets/actions/", cgi.script_name)) {
            if (cgi.request_method != "POST") {
                cfheader(statuscode=405);
                cfheader(name="Allow", value="POST");
                request.errorMessage = "Please use the form to make this change.";
                include "includes/error.cfm";
                return false;
            }
            if (!structKeyExists(form, "csrfToken") || !isSimpleValue(form.csrfToken) || !csrfVerifyToken(form.csrfToken)) {
                cfheader(statuscode=403);
                request.errorMessage = "Your form has expired. Reload the page and try again.";
                include "includes/error.cfm";
                return false;
            }
        }
        return true;
    }

    public void function onError(required any exception, required string eventName) {
        // Do not expose request data, server paths, or stack traces in the browser.
        var reference = createUUID();
        writeLog(file="tiny-ticket-desk", type="error", text="Ticket desk request failed. Reference: " & reference);
        cfcontent(type="text/html; charset=utf-8", reset=true);
        cfheader(statuscode=500);
        request.errorMessage = "We could not complete that request. Please try again. Reference: " & reference;
        include "includes/error.cfm";
    }
}
