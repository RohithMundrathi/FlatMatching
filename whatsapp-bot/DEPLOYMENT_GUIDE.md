# WhatsApp RAG Bot — Complete Deployment Guide

## Answering Your Questions

### Q1: Are embeddings auto-generated when a new flat is added?

**Not automatically with your current app** — but now they can be.  
We've added `supabase/functions/embed-flat/index.ts`, a Supabase Edge Function that auto-generates the embedding.

**Set it up in 3 steps:**

**Step 1 — Deploy the edge function:**
```bash
# In the FlatMatching project root
supabase functions deploy embed-flat --project-ref YOUR_PROJECT_REF

# Set the OpenAI secret for the function
supabase secrets set OPENAI_API_KEY=sk-... --project-ref YOUR_PROJECT_REF
```

**Step 2 — Create a Database Webhook in Supabase Dashboard:**
```
Dashboard → Database → Webhooks → Create a new hook
  Name:   Auto-embed flat
  Table:  flats
  Events: ✅ INSERT
  Type:   Supabase Edge Function
  Function: embed-flat
```

Now every time a flat is inserted (via your React app, Flutter app, or API), the embedding is automatically generated within ~1 second.

**Step 3 — Backfill existing flats (one time only):**
```bash
php embed_existing_flats.php
```

---

### Q2: Deploying on Multiple Phone Numbers (Paid Service)

The architecture for multi-agent/multi-number SaaS:

```
Phone A (+91-9000000001)  →  webhook.php  →  Agent UUID: aaa-bbb-ccc  →  Agent A's flats only
Phone B (+91-9000000002)  →  webhook.php  →  Agent UUID: ddd-eee-fff  →  Agent B's flats only
Phone C (+91-9000000003)  →  webhook.php  →  Agent UUID: ggg-hhh-iii  →  Agent C's flats only
```

**How it works:**
1. Each agent stores their WhatsApp Business Number in their `agents.phone` column
2. `SupabaseRetrieval::findAgentByPhone($senderPhone)` looks up the agent by the *incoming caller's* phone... 

> **Wait — correction for SaaS model:**  
> For multi-number deployment, you should look up by the **receiving number** (the WhatsApp Business Number the user texted), not the sender.  
> The `metadata.phone_number_id` in the payload tells you which number received the message.

**Recommended approach — add a `wa_phone_map` table:**

```sql
-- Run in Supabase SQL Editor
CREATE TABLE IF NOT EXISTS wa_phone_map (
  phone_number_id text PRIMARY KEY,   -- WhatsApp Phone Number ID from Meta
  agent_id        uuid NOT NULL REFERENCES agents(id) ON DELETE CASCADE,
  display_phone   text,               -- e.g. "+919876543210"
  created_at      timestamptz DEFAULT now()
);

-- Example row for Agent 1:
INSERT INTO wa_phone_map (phone_number_id, agent_id, display_phone)
VALUES ('123456789012345', '11111111-1111-1111-1111-111111111111', '+919000000001');
```

Then in `webhook.php`, replace the `findAgentByPhone` call with:
```php
// Look up by WHICH number the user texted (the business number)
$phoneNumId = $value['metadata']['phone_number_id'] ?? '';
$agentId    = $retrieval->findAgentByPhoneNumberId($phoneNumId) ?? DEFAULT_AGENT_ID;
```

Add to `SupabaseRetrieval.php`:
```php
public function findAgentByPhoneNumberId(string $phoneNumberId): ?string
{
    $url = $this->supabaseUrl
        . '/rest/v1/wa_phone_map?select=agent_id'
        . '&phone_number_id=eq.' . urlencode($phoneNumberId)
        . '&limit=1';

    $ch = curl_init($url);
    curl_setopt_array($ch, [
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_HTTPHEADER     => [
            'apikey: '         . $this->serviceRoleKey,
            'Authorization: Bearer ' . $this->serviceRoleKey,
        ],
    ]);
    $rows = json_decode(curl_exec($ch) ?: '[]', true);
    curl_close($ch);
    return $rows[0]['agent_id'] ?? null;
}
```

**Each agent gets:**
- Their own WhatsApp Business Number from Meta
- Registered in `wa_phone_map` table
- All from a single webhook URL — no separate deployments needed ✅

---

### Q3: Tenant Details → Automatic Matching (≥80%)

**Already implemented!** ✅ We added `TenantParser.php` and updated `RagService.php`.

**How it works now:**

When a user sends a message with ≥2 of these signals:
`bhk`, `budget`, `looking for`, `rent`, `family of`, `per month`, etc.

→ The bot automatically switches to **Tenant Matching Mode:**

```
User: "I need a 2BHK in Hyderabad, budget ₹18,000, family of 3"
        ↓
TenantParser::extractTenantDetails()  →  OpenAI extracts JSON
        ↓
TenantParser::upsertTenant()          →  Inserts/updates in `tenants` table
        ↓
find_matches_for_tenant RPC           →  Runs your full matching algorithm
        ↓
Filter: match_score >= 80%
        ↓
Bot replies with 🟢/🟡 ranked flat list
```

**Sample bot reply:**
```
🏠 Great news! Found 3 strong match(es) for your 2BHK requirement:

🟢 1. 2BHK — Banjara Hills
   💰 Rent: ₹17,500/mo | 📐 1200 sqft
   ✅ Match: 92% (Excellent)
   🏷️ Flat No: A-204
   📌 Perfect budget, Located in: Banjara Hills, 2BHK match

🟡 2. 2BHK — Jubilee Hills
   💰 Rent: ₹19,000/mo | 📐 1100 sqft
   ✅ Match: 85% (Good)
   🏷️ Flat No: B-102
```

---

### Q4: What does `TOP_K_RESULTS=5` do?

`TOP_K_RESULTS` controls **how many flats are fetched from the vector database** during the *standard RAG flow* (semantic search).

| Value | Effect |
|---|---|
| `5` (default) | Fetch top-5 most semantically similar flats, send all 5 to the LLM as context |
| `3` | Faster, less context, cheaper (fewer tokens) |
| `10` | More options in the LLM's context, but longer responses and higher token cost |

> **Important:** `TOP_K_RESULTS` only affects the **semantic search (RAG) mode**.  
> It does **NOT** affect the Tenant Matching mode (Q3 above), which uses your full scoring algorithm and returns all matches ≥80%.

**Rule of thumb:** Keep it at `5`. Only increase if users complain the bot misses relevant flats.

---

## Deployment on a WhatsApp Business Number — Step-by-Step

### Prerequisites Checklist

- [ ] A **Meta Business Account** (business.facebook.com)
- [ ] A **Meta Developer Account** (developers.facebook.com)  
- [ ] A **WhatsApp Business App** created in Meta Developer Console
- [ ] A **phone number** (real or virtual — Meta gives you a free test number initially)
- [ ] A **PHP 8.1+ server** with public HTTPS URL (Apache/Nginx)
- [ ] Your **Supabase project** with pgvector enabled
- [ ] An **OpenAI API key**

---

### Phase 1 — Meta WhatsApp Business Setup

#### Step 1: Create a Meta App

1. Go to [developers.facebook.com](https://developers.facebook.com)
2. Click **My Apps → Create App**
3. Select **Business** → Next
4. App name: e.g., `FlatFinder Bot` → Create

#### Step 2: Add WhatsApp Product

1. In your app dashboard → **Add a Product**
2. Click **Set Up** under **WhatsApp**
3. You'll see **WhatsApp → API Setup**

#### Step 3: Get Your Credentials

From **WhatsApp → API Setup**, copy:

| Value | Where | Env Variable |
|---|---|---|
| Phone Number ID | "From" section | `WA_PHONE_NUMBER_ID` |
| Temporary Access Token | Top of the page | `WA_ACCESS_TOKEN` (use Permanent for prod) |
| WhatsApp Business Account ID | Top | (for reference) |

> ⚠️ **Temporary tokens expire in 24h.** For production, generate a **System User Permanent Token**:
> `business.facebook.com → Settings → System Users → Generate Token`  
> Permissions needed: `whatsapp_business_messaging`, `whatsapp_business_management`

---

### Phase 2 — Server Setup

#### Step 1: Clone and configure

```bash
# On your server (Apache/Nginx with PHP 8.1+)
cd /var/www/html   # or your web root
git clone your-repo flatmatching
cd flatmatching/whatsapp-bot

# Create .env from example
cp .env.example .env
nano .env   # Fill in all values
```

#### Step 2: Set file permissions

```bash
chmod 750 sessions/   # auto-created by config.php
chmod 640 .env
chmod 644 webhook.php
```

#### Step 3: Test locally with ngrok (optional, for development)

```bash
# Install ngrok, then:
ngrok http 443   # or port 80

# Use the https:// URL from ngrok as your webhook URL
```

#### Step 4: Verify PHP and cURL

```bash
php -r "echo 'PHP OK: ' . PHP_VERSION . PHP_EOL;"
php -r "echo extension_loaded('curl') ? 'cURL OK' : 'cURL MISSING';"
```

---

### Phase 3 — Register the Webhook in Meta

#### Step 1: Set the Webhook URL

1. Meta Developer Console → Your App → **WhatsApp → Configuration**
2. Click **Edit** next to Webhook
3. **Callback URL:** `https://yourdomain.com/whatsapp-bot/webhook.php`
4. **Verify Token:** same random string as `WA_VERIFY_TOKEN` in your `.env`
5. Click **Verify and Save** ✅

#### Step 2: Subscribe to Fields

Still in **WhatsApp → Configuration → Webhook fields:**
- ✅ Check **messages**
- Click **Subscribe**

---

### Phase 4 — Run the SQL Migration

In **Supabase Dashboard → SQL Editor**, run:

```sql
-- Run 028_whatsapp_rag_setup.sql
-- (Copy-paste the entire file content)
```

Verify:
```sql
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_name = 'flats' AND column_name = 'embedding';
-- Should return: embedding | USER-DEFINED

SELECT proname FROM pg_proc WHERE proname = 'match_flats_by_embedding';
-- Should return one row
```

---

### Phase 5 — Embed Existing Flats

```bash
cd /var/www/html/flatmatching/whatsapp-bot
php embed_existing_flats.php
# Output: ✅ Embedded flat uuid-1
#         ✅ Embedded flat uuid-2
#         Done!
```

---

### Phase 6 — Deploy the Auto-Embed Edge Function

```bash
# From the project root (requires Supabase CLI)
npm install -g supabase

supabase login
supabase link --project-ref YOUR_PROJECT_REF

# Deploy the function
supabase functions deploy embed-flat

# Set secrets
supabase secrets set OPENAI_API_KEY=sk-...
supabase secrets set SUPABASE_SERVICE_ROLE_KEY=your-key
```

Then in **Supabase Dashboard → Database → Webhooks → Create:**
```
Name:       auto-embed-flat
Table:      flats
Events:     INSERT
Type:       Supabase Edge Function  
Function:   embed-flat
```

---

### Phase 7 — Test End-to-End

#### Test 1: Webhook verification
```bash
curl "https://yourdomain.com/whatsapp-bot/webhook.php?\
hub.mode=subscribe&\
hub.verify_token=YOUR_VERIFY_TOKEN&\
hub.challenge=TEST123"
# Expected: TEST123
```

#### Test 2: Simulate incoming message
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
            "text": { "body": "2BHK in Hyderabad under 20000" }
          }],
          "metadata": { "phone_number_id": "YOUR_PHONE_NUMBER_ID" }
        }
      }]
    }]
  }'
# Expected: {"status":"ok"}
```

#### Test 3: Add a test number

In Meta Developer Console → WhatsApp → API Setup:
- **To:** add your personal number as a test recipient
- Send "Hello" from WhatsApp → bot should reply 🎉

---

### Phase 8 — Go Live (Production)

1. **Get a real phone number:**  
   - Use your existing business SIM, or  
   - Buy a virtual number (Twilio, JioCloud, etc.)  
   - Add it in **WhatsApp → Getting Started → Add phone number**

2. **Apply for WhatsApp Business API access** (if not done):  
   - Complete Business Verification in Meta Business Manager  
   - Wait for approval (~2-3 days)  

3. **Generate a permanent access token** (24h tokens won't work in prod)

4. **Set up HTTPS** if not already (Let's Encrypt is free):
   ```bash
   sudo apt install certbot python3-certbot-nginx
   sudo certbot --nginx -d yourdomain.com
   ```

---

### Multi-Number SaaS Deployment Checklist

For each new agent/client:

- [ ] Create them in the `agents` table with their details
- [ ] Add them a WhatsApp Business Number in Meta
- [ ] Get their `phone_number_id` from Meta API Setup
- [ ] Insert a row in `wa_phone_map`: `(phone_number_id, agent_id)`
- [ ] Update their `DEFAULT_AGENT_ID` fallback in `.env` (or use the DB lookup)
- [ ] All agents share the **same** webhook URL and **same** PHP deployment ✅

---

### Nginx Config (Reference)

```nginx
server {
    listen 443 ssl;
    server_name yourdomain.com;

    ssl_certificate     /etc/letsencrypt/live/yourdomain.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/yourdomain.com/privkey.pem;

    root /var/www/html/flatmatching;
    index webhook.php;

    location /whatsapp-bot/ {
        try_files $uri $uri/ =404;
        fastcgi_pass unix:/var/run/php/php8.1-fpm.sock;
        fastcgi_param SCRIPT_FILENAME $document_root$fastcgi_script_name;
        include fastcgi_params;
    }

    # Block direct access to .env and sessions/
    location ~ /\. { deny all; }
    location /whatsapp-bot/sessions/ { deny all; }
}
```

---

### Useful Commands

```bash
# Check PHP error logs
tail -f /var/log/php8.1-fpm.log

# Check nginx logs
tail -f /var/log/nginx/error.log

# Test config.php loads correctly
cd whatsapp-bot && php -r "require 'config.php'; echo SUPABASE_URL . PHP_EOL;"

# Manually embed a single flat
curl -X POST https://YOUR_PROJECT.supabase.co/functions/v1/embed-flat \
  -H "Authorization: Bearer YOUR_ANON_KEY" \
  -H "Content-Type: application/json" \
  -d '{"flat_id": "your-flat-uuid"}'
```
