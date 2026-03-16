# WhatsApp Real Estate RAG Bot 🏠

A PHP-based WhatsApp webhook that uses **RAG (Retrieval-Augmented Generation)** to answer tenant queries about available flats — powered by **OpenAI embeddings**, **Supabase pgvector**, and the **Meta WhatsApp Cloud API**.

## Architecture

```
WhatsApp User
     │ message
     ▼
webhook.php
     │
     ├── Resolve agent_id (by sender phone → Supabase agents table)
     │
     ▼
RagService::answer()
     │
     ├── 1. generateEmbedding(query)        → OpenAI text-embedding-3-small
     │
     ├── 2. searchFlats(embedding, agentId) → Supabase RPC match_flats_by_embedding
     │         ├── Filter: available = TRUE
     │         └── Filter: agent_id = agentId
     │
     ├── 3. buildContext(flats)             → Formatted flat listings text
     │
     ├── 4. generateResponse(query,         → OpenAI gpt-4o-mini
     │         history, context)
     │
     └── 5. ConversationSession             → Persist multi-turn history
     │
     ▼
WhatsAppSender::send()                     → Meta Cloud API → User receives reply
```

## File Structure

```
whatsapp-bot/
├── webhook.php               ← Entry point (expose this URL to Meta)
├── RagService.php            ← RAG orchestration (embed → retrieve → LLM)
├── SupabaseRetrieval.php     ← Supabase vector search + agent phone lookup
├── WhatsAppSender.php        ← Meta WhatsApp Cloud API sender
├── ConversationSession.php   ← Multi-turn session storage (JSON files)
├── config.php                ← .env loader + typed constants
├── composer.json             ← Dependencies (optional — bot uses plain cURL)
├── .env.example              ← Environment variable template
├── sessions/                 ← Auto-created: per-user conversation files
└── README_WHATSAPP_BOT.md    ← This file
```

> **Note:** The bot uses plain PHP `cURL` for all HTTP calls. Composer is optional (only needed if you add future packages).

## Prerequisites

| Requirement | Details |
|---|---|
| PHP | 8.1+ with `curl` extension enabled |
| Supabase project | With `pgvector` extension enabled |
| OpenAI API key | With Embeddings + Chat Completions access |
| Meta Developer account | WhatsApp Business App configured |
| Public HTTPS URL | Required by Meta webhook (use ngrok for local dev) |

## Setup

### Step 1 — Run the SQL Migration

In the **Supabase SQL Editor**, run:

```sql
-- File: 028_whatsapp_rag_setup.sql (in project root)
```

This adds the `embedding vector(1536)` column to `flats` and creates the `match_flats_by_embedding` RPC function.

Verify:
```sql
SELECT column_name, data_type FROM information_schema.columns
WHERE table_name = 'flats' AND column_name = 'embedding';

SELECT proname FROM pg_proc WHERE proname = 'match_flats_by_embedding';
```

### Step 2 — Embed Your Existing Flats

Before the bot can search, each flat needs an embedding. Run this one-time script to generate and store embeddings for all existing flat records:

```php
// embed_existing_flats.php — run once via CLI: php embed_existing_flats.php
require_once __DIR__ . '/config.php';
require_once __DIR__ . '/RagService.php';
require_once __DIR__ . '/SupabaseRetrieval.php';

$rag = new RagService(OPENAI_API_KEY, new SupabaseRetrieval(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY), new ConversationSession(SESSION_DIR));

// Fetch all flats without embeddings
$ch = curl_init(SUPABASE_URL . '/rest/v1/flats?select=id,bhk_type,location,rent,sft,notes,amenities&embedding=is.null');
curl_setopt_array($ch, [
    CURLOPT_RETURNTRANSFER => true,
    CURLOPT_HTTPHEADER => ['apikey: ' . SUPABASE_SERVICE_ROLE_KEY, 'Authorization: Bearer ' . SUPABASE_SERVICE_ROLE_KEY],
]);
$flats = json_decode(curl_exec($ch), true);
curl_close($ch);

foreach ($flats as $flat) {
    $text = "BHK: {$flat['bhk_type']}, Location: {$flat['location']}, Rent: {$flat['rent']}, Size: {$flat['sft']} sqft. {$flat['notes']}";
    $embedding = $rag->generateEmbedding($text);

    $patchCh = curl_init(SUPABASE_URL . '/rest/v1/flats?id=eq.' . $flat['id']);
    curl_setopt_array($patchCh, [
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_CUSTOMREQUEST  => 'PATCH',
        CURLOPT_POSTFIELDS     => json_encode(['embedding' => $embedding]),
        CURLOPT_HTTPHEADER => [
            'Content-Type: application/json',
            'apikey: ' . SUPABASE_SERVICE_ROLE_KEY,
            'Authorization: Bearer ' . SUPABASE_SERVICE_ROLE_KEY,
            'Prefer: return=minimal',
        ],
    ]);
    curl_exec($patchCh);
    curl_close($patchCh);
    echo "✅ Embedded flat {$flat['id']}\n";
    sleep(0); // Add usleep(200000) if hitting OpenAI rate limits
}
echo "Done!\n";
```

### Step 3 — Configure Environment

```bash
cd whatsapp-bot/
cp .env.example .env
nano .env   # Fill in all values
```

| Variable | Where to get it |
|---|---|
| `SUPABASE_URL` | Supabase project → Settings → API |
| `SUPABASE_SERVICE_ROLE_KEY` | Supabase project → Settings → API → Service role key |
| `OPENAI_API_KEY` | platform.openai.com → API keys |
| `WA_PHONE_NUMBER_ID` | Meta Developer → App → WhatsApp → API Setup |
| `WA_ACCESS_TOKEN` | Meta Developer → App → WhatsApp → API Setup |
| `WA_VERIFY_TOKEN` | Any random string you choose |
| `DEFAULT_AGENT_ID` | UUID from your `agents` table (fallback) |

### Step 4 — Deploy & Register Webhook

1. **Deploy** `whatsapp-bot/` to a PHP server with a public HTTPS URL  
   *(Or use [ngrok](https://ngrok.com/) for local testing: `ngrok http 8080`)*

2. In **Meta Developer Console** → Your App → WhatsApp → Configuration:
   - **Webhook URL:** `https://yourdomain.com/whatsapp-bot/webhook.php`
   - **Verify Token:** Same value as `WA_VERIFY_TOKEN` in your `.env`
   - **Subscribe to:** `messages`

3. Click **Verify and Save** ✅

## Testing

### Test Webhook Verification
```bash
curl "https://yourdomain.com/whatsapp-bot/webhook.php?\
hub.mode=subscribe&\
hub.verify_token=YOUR_VERIFY_TOKEN&\
hub.challenge=ECHOTHIS123"
# Expected output: ECHOTHIS123
```

### Simulate an Incoming Message
```bash
curl -X POST https://yourdomain.com/whatsapp-bot/webhook.php \
  -H "Content-Type: application/json" \
  -d '{
    "object": "whatsapp_business_account",
    "entry": [{
      "changes": [{
        "value": {
          "messages": [{
            "from": "919876543210",
            "type": "text",
            "text": { "body": "Show me 2BHK flats in Hyderabad under 20000" }
          }],
          "metadata": { "phone_number_id": "YOUR_PHONE_NUMBER_ID" }
        }
      }]
    }]
  }'
# Expected: {"status":"ok"}  — reply sent to WhatsApp
```

## Special User Commands

| User types | Bot action |
|---|---|
| `reset` / `start over` / `clear` | Clears conversation history |

## How Agent Scoping Works

1. The sender's phone number is extracted from the WhatsApp payload (`from` field)
2. `SupabaseRetrieval::findAgentByPhone()` queries the `agents` table for a matching `phone`
3. If found → use that agent's UUID to scope the vector search  
4. If not found → fall back to `DEFAULT_AGENT_ID` in `.env`
5. The Supabase RPC **hard-filters** results: `available = TRUE AND agent_id = p_agent_id`

## Auto-Embedding New Flats

When you add new flats via your existing app, you need to generate and store their embedding.  
**Recommended approach:** Add a Supabase **database webhook** or **pg_cron job** that calls an edge function to embed newly-inserted flats automatically.

For now, re-run the one-time `embed_existing_flats.php` script after bulk inserts.

## Security Notes

- ✅ Service Role Key is only used server-side (never exposed to browser)
- ✅ Agent scoping is enforced at the database level via the RPC function
- ✅ `sessions/` directory stores only sanitised phone-based filenames
- ⚠️ Add `X-Hub-Signature-256` verification for production (Meta HMAC signature on POST body)
