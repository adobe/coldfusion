component output="false" {
    public any function init(required string dataFile) {
        variables.dataFile = arguments.dataFile;
        variables.lockName = "TicketFile_" & hash(arguments.dataFile);
        variables.seedFile = getDirectoryFromPath(variables.dataFile) & "tickets.seed.json";
        if (!fileExists(variables.dataFile)) {
            lock name=variables.lockName type="exclusive" timeout=10 {
                if (!fileExists(variables.dataFile)) fileCopy(variables.seedFile, variables.dataFile);
            }
        }
        return this;
    }

    // The form, validation, and form recovery all use these same limits.
    public struct function getFieldLimits() {
        return {customerName: 100, customerEmail: 254, productArea: 40, urgency: 20, subject: 160, description: 6000};
    }

    public numeric function getResponseMaxLength() {
        return 6000;
    }

    public array function getProductAreas() {
        return ["Billing", "Login / Access", "Performance", "Installation", "General Question"];
    }

    public array function getUrgencies() {
        return ["Low", "Normal", "High", "Critical"];
    }

    public array function getStatuses() {
        return ["New", "In Review", "Waiting on Customer", "Resolved"];
    }

    public array function getAll() {
        var tickets = [];
        lock name=variables.lockName type="readonly" timeout=10 {
            tickets = readTickets();
        }
        // ISO UTC timestamps sort naturally, newest first.
        arraySort(tickets, function(a, b) { return compare(b.createdAt, a.createdAt); });
        return tickets;
    }

    public struct function getById(required string id) {
        for (var ticket in getAll()) {
            if (ticket.id == arguments.id) return ticket;
        }
        return {};
    }

    public string function create(required struct fields) {
        var limits = getFieldLimits();
        var ticket = {};
        for (var field in limits) {
            if (!structKeyExists(arguments.fields, field) || !isSimpleValue(arguments.fields[field]) || !len(trim(arguments.fields[field]))) {
                throw(type="TicketValidation", message="Please complete every field.");
            }
            ticket[field] = trim(arguments.fields[field]);
            if (len(ticket[field]) > limits[field]) {
                throw(type="TicketValidation", message="One of the fields is too long. Please shorten it and try again.");
            }
        }
        if (!isValid("email", ticket.customerEmail)) {
            throw(type="TicketValidation", message="Please enter a valid email address.");
        }
        if (!arrayFind(getProductAreas(), ticket.productArea) || !arrayFind(getUrgencies(), ticket.urgency)) {
            throw(type="TicketValidation", message="Please choose a product area and urgency from the lists.");
        }

        ticket.id = createUUID();
        ticket.status = "New";
        ticket.response = "";
        // The original customer message stays in description; replies are appended here.
        ticket.messages = [];
        ticket.createdAt = utcNow();
        ticket.updatedAt = ticket.createdAt;

        // Keep the entire read/change/write inside one lock to avoid lost updates.
        lock name=variables.lockName type="exclusive" timeout=10 {
            var tickets = readTickets();
            arrayAppend(tickets, ticket);
            writeTickets(tickets);
        }
        return ticket.id;
    }

    public void function updateStatus(required string id, required string status) {
        if (!arrayFind(getStatuses(), arguments.status)) {
            throw(type="TicketValidation", message="Please choose a valid status.");
        }
        lock name=variables.lockName type="exclusive" timeout=10 {
            var tickets = readTickets();
            var position = findPosition(tickets, arguments.id);
            tickets[position].status = arguments.status;
            tickets[position].updatedAt = utcNow();
            writeTickets(tickets);
        }
    }

    public void function saveResponse(required string id, required string response, boolean send=false) {
        validateMessage(arguments.response);
        lock name=variables.lockName type="exclusive" timeout=10 {
            var tickets = readTickets();
            var position = findPosition(tickets, arguments.id);
            var timestamp = utcNow();
            if (arguments.send) {
                // Mock Send adds to the thread. No email or external delivery occurs.
                arrayAppend(tickets[position].messages, {role: "support", text: trim(arguments.response), createdAt: timestamp});
                tickets[position].response = "";
            } else {
                tickets[position].response = trim(arguments.response);
            }
            tickets[position].updatedAt = timestamp;
            writeTickets(tickets);
        }
    }

    public void function addCustomerReply(required string id, required string message) {
        validateMessage(arguments.message);
        lock name=variables.lockName type="exclusive" timeout=10 {
            var tickets = readTickets();
            var position = findPosition(tickets, arguments.id);
            var timestamp = utcNow();
            arrayAppend(tickets[position].messages, {role: "customer", text: trim(arguments.message), createdAt: timestamp});
            tickets[position].updatedAt = timestamp;
            writeTickets(tickets);
        }
    }

    public void function resetToDefaults() {
        lock name=variables.lockName type="exclusive" timeout=10 {
            fileCopy(variables.seedFile, variables.dataFile);
        }
    }

    private void function validateMessage(required string message) {
        if (!len(trim(arguments.message)) || len(arguments.message) > getResponseMaxLength()) {
            throw(type="TicketValidation", message="The message is empty or too long.");
        }
    }

    private numeric function findPosition(required array tickets, required string id) {
        for (var i = 1; i <= arrayLen(arguments.tickets); i++) {
            if (arguments.tickets[i].id == arguments.id) return i;
        }
        throw(type="TicketNotFound", message="This ticket could not be found.");
    }

    private array function readTickets() {
        return deserializeJSON(fileRead(variables.dataFile, "utf-8"));
    }

    private void function writeTickets(required array tickets) {
        fileWrite(variables.dataFile, serializeJSON(arguments.tickets), "utf-8");
    }

    private string function utcNow() {
        return dateTimeFormat(dateConvert("local2utc", now()), "yyyy-mm-dd'T'HH:nn:ss'Z'");
    }
}
