# WhatsApp Bot — Agent-Only Architecture

## System Design: One Bot, Many Agents

```
                    ┌─────────────────────────────────────────────────┐
                    │          ONE WhatsApp Business Number            │
                    │         (e.g. +91-XXXXXXXXXX / the bot)         │
                    └─────────────────────────────────────────────────┘
                                           ▲
                    ┌──────────────────────┼──────────────────────┐
                    │                      │                      │
               Agent A                 Agent B                Agent C
          (+91-9876543210)        (+91-9111111111)       (+91-9222222222)
          texts the bot           texts the bot          texts the bot
               ↓                       ↓                       ↓
         Sees ONLY                Sees ONLY              Sees ONLY
         Agent A's flats          Agent B's flats        Agent C's flats
```

**Key principle:** Agents themselves are the bot users. Each agent texts the bot from their own registered phone. The bot identifies **who** sent the message and scopes all data to that agent automatically.

---

## Step-by-Step Webhook Flow

### Step 1 — Agent Sends a Message

```
Agent Rajesh (+91-9876543210) texts the bot:
"Show me 2BHK matches under 20k in Hyderabad"
```

---

### Step 2 — Meta Delivers Webhook Payload

```json
POST https://yourdomain.com/whatsapp-bot/webhook.php

{
  "object": "whatsapp_business_account",
  "entry": [{
    "changes": [{
      "value": {
        "messages": [{
          "from": "919876543210",       ← Agent's own phone number
          "type": "text",
          "text": { "body": "Show me 2BHK matches under 20k in Hyderabad" }
        }],
        "metadata": {
          "phone_number_id": "bot-number-id"   ← The bot's WhatsApp number
        }
      }
    }]
  }]
}
```

The critical field is **`from`** — it tells the system which agent sent the message.

---

### Step 3 — Agent Identification (webhook.php)

```php
$from = $message['from'];  // "919876543210"

// One DB call via Supabase RPC:
$agentId = $retrieval->findAgentBySenderPhone($from);
// → calls get_agent_by_phone("919876543210")
// → SELECT agent_id FROM agent_phone_map WHERE phone_number = '919876543210' AND status = 'active'
// → returns "aaa-bbb-ccc-agent-uuid"
```

If the phone is **not registered** → bot replies *"This service is for registered agents only"* and exits. No data is exposed.

---

### Step 4 — All Data Scoped to Agent

Once `agent_id` is known, every single database query is filtered:

```sql
-- Flat search (via match_flats_by_embedding RPC):
WHERE agent_id = 'aaa-bbb-ccc'
  AND available = TRUE

-- Tenant matching:
WHERE agent_id = 'aaa-bbb-ccc'

-- Session storage:
WHERE phone = '919876543210'   ← phone is only an agent if step 3 passed
```

Agent A can **never** see Agent B's data because the `agent_id` filter comes from the verified phone lookup, not from any user input.

---

### Step 5 — RAG / Matching Engine

```
User message: "2BHK under 20k Hyderabad"
        ↓
TenantParser detects tenant requirement signals:
  ["bhk", "under", "Hyderabad"]          → intent detected ✅
        ↓
OpenAI extracts structured data:
  { bhk_type: 2, budget_max: 20000, preferred_locations: ["Hyderabad"] }
        ↓
Tenant upserted in `tenants` table (agent_id scoped)
        ↓
calculate_tenant_flat_matches(tenant_id)
        ↓
Filter: match_score >= 80%
        ↓
Format as WhatsApp reply
```

For **general queries** (not tenant details), the semantic RAG flow runs:
```
Query → OpenAI embedding → match_flats_by_embedding RPC → TOP_K=5 results → LLM
```

---

### Step 6 — "Show More Results" Pagination

```
First search:
  → Fetch 5 results → return to agent → save embedding + offset=5 in session

Agent replies: "show more" / "more results" / "next"
  → Load stored embedding (no new OpenAI call)
  → Fetch 10 total from Supabase → slice rows 6-10
  → Filter similarity > 80% → return new batch
  → Update offset to 10

Agent replies: "show more" again
  → Fetch 15 total → slice rows 11-15...
```

The session file/row stores:
```json
{
  "history":    [...conversation...],
  "pagination": {
    "query_embedding": [...1536 floats...],
    "agent_id":        "uuid",
    "last_offset":     5,
    "threshold":       80
  }
}
```

---

## Database Schema

### `agent_phone_map` — Phone-to-Agent Registry

```sql
agent_id     uuid   → FK to agents.id
phone_number text   → "919876543210" (no + prefix, E.164)
status       text   → 'active' | 'inactive' | 'suspended'
```

> This table is the **access control layer**. Only registered, active numbers can use the bot.

---

### `agents` — Agent Master Record

```sql
id                  uuid
name                text
email               text
phone               text        ← Can mirror agent_phone_map for the app
subscription_status text
created_at          timestamptz
```

---

### `flats` — Properties (agent scoped)

```sql
id               uuid
agent_id         uuid   → FK to agents.id   ← EVERY query filtered by this
bhk_type         int
location         text
rent             numeric
sft              int
available        boolean
embedding        vector(1536)   ← For semantic search
amenities        text[]
furnishing_type  text
notes            text
```

---

### `tenants` — Tenant Requirements (agent scoped)

```sql
id                   uuid
agent_id             uuid   → FK to agents.id   ← EVERY query filtered by this
name                 text
phone                text
bhk_type             int
budget_min/max       numeric
preferred_locations  text[]
```

---

### `agent_sessions` — Conversation State (DB-backed)

```sql
phone        text   → agent's WhatsApp number (PK)
agent_id     uuid   → FK to agents.id
history      jsonb  → [{role, content}, ...]  last 10 messages
pagination   jsonb  → {query_embedding, last_offset, threshold}
updated_at   timestamptz
```

> Using the **database session** (`DbSession.php`) instead of files is recommended for Hostinger — no filesystem permission issues, queryable, cleaning up is one SQL command.

---

## Data Isolation — Security Summary

| Layer | Enforcement |
|---|---|
| **Webhook entry** | `findAgentBySenderPhone($from)` — unregistered numbers rejected immediately |
| **Vector search RPC** | `match_flats_by_embedding` has `AND agent_id = p_agent_id` hardcoded |
| **Tenant matching RPC** | `calculate_tenant_flat_matches` scoped to tenant's agent_id |
| **Tenant upsert** | `TenantParser::upsertTenant()` always writes `agent_id` to the row |
| **Database RLS** | Supabase Row Level Security as last-line defence for all tables |

---

## Deployment on Hostinger

### Files to upload via FTP/FileManager

```
public_html/
└── whatsapp-bot/
    ├── webhook.php          ← Public entry point
    ├── config.php
    ├── RagService.php
    ├── TenantParser.php
    ├── SupabaseRetrieval.php
    ├── WhatsAppSender.php
    ├── ConversationSession.php   ← File sessions (default)
    ├── DbSession.php             ← DB sessions (better for production)
    └── .env                      ← Environment variables (never public)
```

### Session Options on Hostinger

| Mode | Class | Storage | Best For |
|---|---|---|---|
| **File sessions** | `ConversationSession.php` | `sessions/*.json` on disk | Simple setup, dev |
| **DB sessions** | `DbSession.php` | `agent_sessions` table in Supabase | Production, multi-server |

**To switch to DB sessions**, change 3 lines in `webhook.php`:
```php
// Replace:
$session = new ConversationSession(SESSION_DIR);

// With:
require_once __DIR__ . '/DbSession.php';
$session = new DbSession(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY);
```
The `RagService` API is identical — no other changes needed.

### Hostinger `.htaccess` (add to `whatsapp-bot/`)

```apache
# Block direct access to sensitive files
<FilesMatch "\.(env|json|md|php)$">
  Order Allow,Deny
  Deny from all
</FilesMatch>

# Only allow webhook.php
<Files "webhook.php">
  Allow from all
</Files>

# Increase timeout for OpenAI calls
php_value max_execution_time 60
php_value memory_limit 128M
```

### Cron Job for Session Cleanup (Hostinger → Advanced → Cron Jobs)

```bash
# Run every Sunday at midnight — clean sessions older than 30 days
0 0 * * 0 mysql -u dbuser -p'pass' dbname -e "DELETE FROM agent_sessions WHERE updated_at < NOW() - INTERVAL 30 DAY;"
```
Or via Supabase SQL (if using pg_cron):
```sql
SELECT cron.schedule('clean-sessions', '0 0 * * 0',
  $$DELETE FROM agent_sessions WHERE updated_at < now() - INTERVAL '30 days'$$);
```

---

## SQL — Register a New Agent

After running `029_agent_phone_map_sessions.sql`, register agents like this:

```sql
-- 1. Find the agent's UUID
SELECT id, name FROM agents WHERE email = 'rajesh@example.com';

-- 2. Register their WhatsApp number (no + prefix)
INSERT INTO agent_phone_map (agent_id, phone_number, description)
VALUES ('aaa-bbb-ccc-uuid', '919876543210', 'Rajesh Kumar - Primary Number');

-- 3. To suspend (instantly locks out the agent):
UPDATE agent_phone_map SET status = 'suspended' WHERE phone_number = '919876543210';

-- 4. To remove (agent can no longer use the bot):
DELETE FROM agent_phone_map WHERE phone_number = '919876543210';
```

---

## Complete Flow Diagram

```
Agent texts bot
       ↓
[Meta WhatsApp Cloud API]
       ↓
POST webhook.php
  ├─ Extract: from = "919876543210"
  ├─ Extract: message.text.body = "2BHK under 20k Hyderabad"
       ↓
[SupabaseRetrieval::findAgentBySenderPhone]
  ├─ get_agent_by_phone("919876543210")
  ├─ → agent_id = "aaa-bbb-ccc" ✅
  └─ → null = REJECT (not registered) 🚫
       ↓
[RagService::answer(phone, agent_id, message)]
  ├─ isShowMoreRequest?     → handleShowMore (reuse embedding, next page)
  ├─ isTenantRequirement?   → TenantParser (extract → upsert → match ≥80%)
  └─ else                   → RAG (embed → vector search → LLM)
       ↓
[WhatsAppSender::send(from, reply)]
       ↓
Agent receives formatted flat list ✅
```
