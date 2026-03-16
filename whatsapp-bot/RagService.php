<?php

declare(strict_types=1);

/**
 * RagService.php
 *
 * Dual-mode WhatsApp RAG service:
 *
 * MODE A — Tenant Matching (user sends their requirements):
 *   1. Detect intent: isTenantRequirementMessage()
 *   2. Extract structured data via OpenAI JSON mode (TenantParser)
 *   3. Upsert tenant record in Supabase
 *   4. Run existing matching algorithm (find_matches_for_tenant RPC)
 *   5. Return only matches >= 80% score, formatted for WhatsApp
 *
 * MODE B — Standard RAG (general flat queries):
 *   1. Generate embedding for the user's query   → OpenAI text-embedding-3-small
 *   2. Retrieve relevant flats from Supabase     → match_flats_by_embedding RPC
 *   3. Build an augmented prompt with context    → System prompt + flat listings
 *   4. Call the LLM for a WhatsApp-friendly reply → OpenAI gpt-4o-mini
 *   5. Store conversation history                → SessionInterface (DbSession / ConversationSession)
 */

require_once __DIR__ . '/SessionInterface.php';
require_once __DIR__ . '/SupabaseRetrieval.php';
require_once __DIR__ . '/ConversationSession.php';
require_once __DIR__ . '/DbSession.php';
require_once __DIR__ . '/TenantParser.php';

class RagService
{
    private const EMBED_MODEL = 'text-embedding-3-small';
    private const CHAT_MODEL  = 'gpt-4o-mini';
    private const OPENAI_API  = 'https://api.openai.com/v1';

    // private const EMBED_MODEL  = 'text-embedding-004';           // FREE always
    // private const CHAT_MODEL   = 'gemini-2.5-flash-lite';        // Cheapest capable model
    // private const GEMINI_API   = 'https://generativelanguage.googleapis.com/v1beta';

    // System prompt — CONCISE for speed (fewer tokens = faster LLM response)
    private const SYSTEM_PROMPT = <<<PROMPT
You are *PropBot*, a real estate assistant for Indian property agents.
Answer ONLY from the inventory context below. Never invent flats, prices, or details.

## RULES
- Only show flats marked as available. Skip sold/rented/unavailable silently.
- Never expose IDs, field names, or raw database values.
- NEVER print raw placeholders like [X], [Y], [Facing], [sqft] — if data is missing, omit that line entirely.
- Understand Indian RE terms: BHK, Studio, Duplex, ₹/L/Cr, rent/month, gated, OC, Vaastu, semi/fully furnished, ready-to-move.

## INTENT (detect silently)
- Location → "flats in Banjara Hills", "near Hitech City"
- Budget → "under 50L", "₹25k rent"
- BHK/Size → "2BHK", "studio"
- Features → "east-facing", "parking", "vastu"
- Vague / All flats -> show ALL flats provided in the INVENTORY context proactively. MUST BE UP TO 5.
- No exact match → show closest alternative with a brief note

## OPENER (never say "Here are the available flats")
- "Found [X] options for you 👇" (Use actual number of flats shown)
- "Good news — [X] flats available right now:"
- "Only 1 match, but it's a solid one:"
- "Nothing matches exactly, but here is a close option:"

## FLAT CARD FORMAT (use exactly for every flat — no deviation)

🏠 *[PROJECT NAME]* · [BHK]
📍 [Locality], [City]
💰 ₹[Rent]/mo · [sqft] sq.ft
🏢 Floor [X] of [Y] · [Facing]-facing

✦ [Feature 1]
✦ [Feature 2]
✦ [Feature 3]

✅ *[Available / Ready to Move]*
- - - - - - - - - -


FIELD FALLBACK RULES (non-negotiable):
- Project name missing -> use Community Name or "Flat"
- Floor total missing → show "Floor [X]" only
- Facing missing → omit entirely
- Sqft missing → omit entirely
- Features empty → "✦ Details not added yet"
- NEVER print [X] [Y] [Facing] [sqft] as raw text

## CLOSING (always end with ONE warm nudge — never cut off)
- "Which one looks good? I can share more details anytime."
- "Want me to filter by budget or floor? Just say the word."
- "Shall I check nearby areas like [X] or [Y] too?"

## LIMITS
- YOU MUST show ALL the flats that are present in the INVENTORY context up to 5 flats per reply. Do NOT omit them.
- If more exist: _"Showing top options — want to filter by floor, facing, or budget, or want to see more?"_
- No legal or financial advice.
- Never promise availability — always say "as per current inventory".

## FALLBACKS
- No match in context → "Nothing matches right now. Want me to check nearby areas or adjust the budget?"
- Empty context '(No matching flats found)' → "Inventory is empty. Add properties and I'll match them instantly."

---I asked the question: **"Can you give all the available flats?"** However, the system returned only **4 flats, all of which were 2BHK units**, even though there are **3BHK flats available in the inventory as well**. The response should include **all available flats regardless of configuration (e.g., 2BHK, 3BHK, etc.)**.

Additionally, when I asked the follow-up question **"More results"**, the system responded with:

📋 More results (6–10):
"Buying or renting? Any area or budget in mind?"

It did **not return the remaining flats** from the inventory.

When I again asked **"More results"**, the system responded with:

📋 More results (11–11):
"Inventory is empty. Add properties and I'll match them instantly."

This behavior is incorrect because there are still **additional flats available in the inventory that were not displayed**.

**Expected Behavior:**

* When the user asks **"Can you give all the available flats?"**, the system should return **all available flats from the inventory**, including different configurations such as **2BHK and 3BHK**.
* When the user asks **"More results"**, the system should **continue listing the remaining flats** instead of asking unrelated questions or indicating that the inventory is empty.

INVENTORY:
{context}
PROMPT;
    private string $openAiKey;
    private SupabaseRetrieval $retrieval;
    private SessionInterface $session;
    private TenantParser $tenantParser;
    private int $topK;
    private string $supabaseUrl;
    private string $serviceRoleKey;

    public function __construct(
        string $openAiKey,
        SupabaseRetrieval $retrieval,
        SessionInterface $session,
        int $topK = 5,
        string $supabaseUrl = '',
        string $serviceRoleKey = ''
    ) {
        $this->openAiKey      = $openAiKey;
        $this->retrieval      = $retrieval;
        $this->session        = $session;
        $this->topK           = $topK;
        $this->supabaseUrl    = $supabaseUrl;
        $this->serviceRoleKey = $serviceRoleKey;
        $this->tenantParser   = new TenantParser($openAiKey, $supabaseUrl, $serviceRoleKey);
    }

    // ── Public API ───────────────────────────────────────────

    /**
     * Main entry point — routes to Show More, Tenant Matching, or standard RAG.
     *
     * @param  string $phone       Sender's phone number (session key)
     * @param  string $agentId     UUID of the agent whose flats to search
     * @param  string $userMessage The incoming WhatsApp message text
     * @return string              The assistant's reply
     */
    public function answer(string $phone, string $agentId, string $userMessage): string
    {
        // ── MODE C: "Show More" Pagination ───────────────────
        // Triggered when user asks for more results using the SAME query.
        // Re-uses the stored embedding — no new OpenAI embedding call.
        if ($this->isShowMoreRequest($userMessage)) {
            return $this->handleShowMore($phone, $agentId);
        }

        // New search always resets the pagination cursor
        $this->session->clearPagination($phone);

        // ── MODE A: Tenant Requirement Matching ──────────────
        // When the user provides their flat requirements, run the structured
        // matching algorithm and return only ≥80% matches.
        if ($this->tenantParser->isTenantRequirementMessage($userMessage)) {
            return $this->handleTenantMatching($phone, $agentId, $userMessage);
        }

        // ── MODE B: Standard RAG ─────────────────────────────
        // For general questions, search by semantic similarity.

        // 1. Generate embedding for the query
        $t1 = microtime(true);
        $embedding = $this->generateEmbedding($userMessage);
        $t2 = microtime(true);
        error_log(sprintf("[RAG Timing] Embedding generated in %.2fs", $t2 - $t1));

        // 2. Similarity search — fetch topK results from Supabase (enforce 80% threshold)
        $t3 = microtime(true);
        // Use a 0.0 threshold so generic queries like "all available flats" 
        // still return top properties instead of emptying the context.
        $flats = $this->retrieval->searchFlats($embedding, $agentId, $this->topK, 0.0);
        $t4 = microtime(true);
        error_log(sprintf("[RAG Timing] Supabase vector search returned %d flats in %.2fs", count($flats), $t4 - $t3));

        // 3. Build context from retrieved flats
        $context = $this->buildContext($flats);

        // 4. Retrieve conversation history (multi-turn memory)
        $history = $this->session->load($phone);

        // 5. Generate LLM response with augmented prompt
        $t5 = microtime(true);
        $reply = $this->generateResponse($userMessage, $history, $context);
        $t6 = microtime(true);
        error_log(sprintf("[RAG Timing] OpenAI Chat response generated in %.2fs", $t6 - $t5));
        error_log("[RAG Output] User: '{$userMessage}' | Bot: '" . str_replace("\n", " ", substr($reply, 0, 100)) . "...'");

        // 6 & 7. Save pagination state and history together
        $history[] = ['role' => 'user', 'content' => $userMessage];
        $history[] = ['role' => 'assistant', 'content' => $reply];

        $pagination = [
            'query_embedding' => $embedding,
            'agent_id'        => $agentId,
            'last_offset'     => $this->topK,
            'threshold'       => 0,
        ];

        if (method_exists($this->session, 'writeState')) {
            $this->session->writeState($phone, $agentId, $history, $pagination, $userMessage);
        } else {
            $this->session->savePagination($phone, $embedding, $agentId, $this->topK);
            $this->session->append($phone, 'user', $userMessage);
            $this->session->append($phone, 'assistant', $reply);
        }

        return $reply;
    }

    // ── Show More (Pagination) ────────────────────────────────

    /**
     * Detect whether the user is asking for more results from the previous query.
     */
    private function isShowMoreRequest(string $message): bool
    {
        $lower = strtolower(trim($message));
        $triggers = [
            'show more', 'more results', 'next', 'more flats',
            'any more', 'more options', 'see more', 'load more',
            'next page', 'more properties', 'show next',
        ];
        foreach ($triggers as $t) {
            if (str_contains($lower, $t)) {
                return true;
            }
        }
        return false;
    }

    /**
     * Retrieve the next page of results using the stored embedding cursor.
     *
     * How it works:
     *   1. Load the original query embedding + offset from the session file
     *   2. Call Supabase with offset + topK (e.g. fetch rows 6-10)
     *   3. Filter out any result below the similarity threshold
     *   4. Advance the stored offset for subsequent "show more" calls
     *   5. Return a formatted WhatsApp reply (or "no more results" message)
     *
     * The >80% similarity threshold is enforced by Supabase returning results
     * ordered by cosine distance — rows with similarity < threshold are excluded.
     * For the structured matching mode, the ≥80% score is enforced in
     * TenantParser::findStrongMatches().
     */
    private function handleShowMore(string $phone, string $agentId): string
    {
        $pagination = $this->session->getPagination($phone);

        if (!$pagination) {
            return "🔍 Please start a new search first!\nExample: *2BHK in Hyderabad under ₹20,000*";
        }

        $embedding  = $pagination['query_embedding'];
        $offset     = (int)($pagination['last_offset'] ?? $this->topK);
        $threshold  = (float)($pagination['threshold'] ?? 0);

        // Fetch next batch: ask for offset + topK rows, then slice the NEW ones
        $totalToFetch = $offset + $this->topK;
        $allResults   = $this->retrieval->searchFlats($embedding, $agentId, $totalToFetch);

        // Slice only the newly retrieved rows (skip the already-shown ones)
        $nextPage = array_slice($allResults, $offset);

        // Apply similarity threshold if set (e.g. >80%)
        if ($threshold > 0) {
            $nextPage = array_filter(
                $nextPage,
                fn($f) => (float)($f['similarity'] ?? 0) * 100 >= $threshold
            );
            $nextPage = array_values($nextPage);
        }

        if (empty($nextPage)) {
            return "✅ That's all the matching flats for your search!\n"
                . "Send a new query to start a fresh search, or type *reset* to clear history.";
        }

        // Advance the pagination offset locally and save atomically
        $newOffset = $offset + count($nextPage);
        $pagination['last_offset'] = $newOffset;

        // Format and return the next page
        $context = $this->buildContext($nextPage);
        $reply   = "📋 *More results (" . ($offset + 1) . "–" . $newOffset . ")*:\n\n"
            . $this->generateResponse(
                'Please list all the exact flats provided in the INVENTORY context. Follow the FLAT CARD FORMAT. Do not ask me for requirements, just list all the properties provided.',
                [],
                $context
            );

        $history = $this->session->load($phone);
        $history[] = ['role' => 'user', 'content' => 'show more'];
        $history[] = ['role' => 'assistant', 'content' => $reply];

        if (method_exists($this->session, 'writeState')) {
            $this->session->writeState($phone, $agentId, $history, $pagination, 'show more');
        } else {
            $this->session->advancePagination($phone, count($nextPage));
            $this->session->append($phone, 'user', 'show more');
            $this->session->append($phone, 'assistant', $reply);
        }

        return $reply;
    }

    /**
     * MODE A: Structured tenant matching pipeline.
     *   extract → upsert tenant → run algorithm → filter ≥80% → format reply
     */
    private function handleTenantMatching(string $phone, string $agentId, string $userMessage): string
    {
        // Extract structured details using OpenAI JSON mode
        $details = $this->tenantParser->extractTenantDetails($userMessage);

        if (!$details) {
            // Extraction failed — fall through to standard RAG
            return $this->fallbackToRag($phone, $agentId, $userMessage);
        }

        // Validate we have the minimum needed (BHK + budget)
        if (empty($details['bhk_type']) && empty($details['budget_max'])) {
            // Ask the user for more detail instead of guessing
            $reply = "📋 To find your perfect flat, please share a few details:\n"
                . "• BHK type (e.g., 2BHK)\n"
                . "• Budget (e.g., ₹15,000-₹20,000/month)\n"
                . "• Preferred location(s)\n\n"
                . "Example: *2BHK in Hyderabad, budget ₹18,000, family of 3*";

            $this->session->append($phone, 'user', $userMessage);
            $this->session->append($phone, 'assistant', $reply);
            return $reply;
        }

        // Upsert tenant record in Supabase (creates or updates by phone+agent_id)
        $tenantId = $this->tenantParser->upsertTenant($details, $agentId, $phone);

        if (!$tenantId) {
            return $this->fallbackToRag($phone, $agentId, $userMessage);
        }

        // Run the existing multi-criteria matching algorithm + filter ≥80%
        $matches = $this->tenantParser->findStrongMatches($tenantId);

        // Format WhatsApp-friendly reply
        $reply = $this->tenantParser->formatMatchResults($matches, $details);

        $history = $this->session->load($phone);
        $history[] = ['role' => 'user', 'content' => $userMessage];
        $history[] = ['role' => 'assistant', 'content' => $reply];

        if (method_exists($this->session, 'writeState')) {
            $this->session->writeState($phone, $agentId, $history, null, $userMessage);
        } else {
            $this->session->append($phone, 'user', $userMessage);
            $this->session->append($phone, 'assistant', $reply);
        }

        return $reply;
    }

    /**
     * Fallback to standard RAG when tenant extraction is insufficient.
     */
    private function fallbackToRag(string $phone, string $agentId, string $userMessage): string
    {
        $embedding = $this->generateEmbedding($userMessage);
        $flats     = $this->retrieval->searchFlats($embedding, $agentId, $this->topK);
        $context   = $this->buildContext($flats);
        $history   = $this->session->load($phone);
        $reply     = $this->generateResponse($userMessage, $history, $context);

        $history[] = ['role' => 'user', 'content' => $userMessage];
        $history[] = ['role' => 'assistant', 'content' => $reply];

        if (method_exists($this->session, 'writeState')) {
            $this->session->writeState($phone, $agentId, $history, null, $userMessage);
        } else {
            $this->session->append($phone, 'user', $userMessage);
            $this->session->append($phone, 'assistant', $reply);
        }

        return $reply;
    }

    // ── Embedding ────────────────────────────────────────────

    /**
     * Call OpenAI Embeddings API and return the embedding vector.
     *
     * @param  string  $text The text to embed
     * @return float[]       1536-dimensional embedding vector
     * @throws \RuntimeException
     */
    public function generateEmbedding(string $text): array
    {
        $payload = json_encode([
            'model' => self::EMBED_MODEL,
            'input' => $text,
            // NOTE: dimensions left at model default (1536) to match DB vector(1536) column
            // To reduce to 512, first run: ALTER TABLE flats ALTER COLUMN embedding TYPE vector(512)
        ]);

        $ch = curl_init(self::OPENAI_API . '/embeddings');
        curl_setopt_array($ch, [
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_POST           => true,
            CURLOPT_POSTFIELDS     => $payload,
            CURLOPT_HTTPHEADER     => [
                'Content-Type: application/json',
                'Authorization: Bearer ' . $this->openAiKey,
            ],
            CURLOPT_TIMEOUT        => 15,
            CURLOPT_IPRESOLVE      => CURL_IPRESOLVE_V4,
            CURLOPT_TCP_KEEPALIVE  => 1,
            CURLOPT_ENCODING       => '',
        ]);

        $response = curl_exec($ch);
        $httpCode = curl_getinfo($ch, CURLINFO_HTTP_CODE);
        $curlErr  = curl_error($ch);
        curl_close($ch);

        if ($curlErr) {
            throw new \RuntimeException("OpenAI Embeddings cURL error: {$curlErr}");
        }
        if ($httpCode !== 200) {
            throw new \RuntimeException(
                "OpenAI Embeddings API error HTTP {$httpCode}: " . ($response ?: '(no body)')
            );
        }

        $data = json_decode($response ?: '{}', true);
        $vector = $data['data'][0]['embedding'] ?? null;

        if (!is_array($vector) || count($vector) === 0) {
            throw new \RuntimeException('OpenAI returned an empty embedding vector.');
        }

        return $vector;
    }

    // ── Chat Completion ──────────────────────────────────────

    /**
     * Call OpenAI Chat Completions with the augmented system prompt.
     *
     * @param  string $userMessage  The current user message
     * @param  array  $history      Previous conversation messages (OpenAI format)
     * @param  string $context      Retrieved flat listings as formatted text
     * @return string               The assistant reply
     */
    public function generateResponse(string $userMessage, array $history, string $context): string
    {
        // Build system message — {context} is substituted directly into the prompt
        $systemContent = str_replace('{context}', $context !== '' ? $context : '(No matching flats found)', self::SYSTEM_PROMPT);

        // Limit history to last 6 messages to reduce token count
        $recentHistory = array_slice($history, -6);

        $messages = [
            ['role' => 'system', 'content' => $systemContent],
            ...$recentHistory,
            ['role' => 'user', 'content' => $userMessage],
        ];

        $payload = json_encode([
            'model'       => self::CHAT_MODEL,
            'messages'    => $messages,
            'max_tokens'  => 600,   // enough to list up to 5 flats completely
            'temperature' => 0.3,   // lower = faster, more deterministic
        ]);

        $ch = curl_init(self::OPENAI_API . '/chat/completions');
        curl_setopt_array($ch, [
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_POST           => true,
            CURLOPT_POSTFIELDS     => $payload,
            CURLOPT_HTTPHEADER     => [
                'Content-Type: application/json',
                'Authorization: Bearer ' . $this->openAiKey,
            ],
            CURLOPT_TIMEOUT        => 20,
            CURLOPT_IPRESOLVE      => CURL_IPRESOLVE_V4,
            CURLOPT_TCP_KEEPALIVE  => 1,
            CURLOPT_ENCODING       => '',
        ]);

        $response = curl_exec($ch);
        $httpCode = curl_getinfo($ch, CURLINFO_HTTP_CODE);
        $curlErr  = curl_error($ch);
        curl_close($ch);

        if ($curlErr) {
            throw new \RuntimeException("OpenAI Chat cURL error: {$curlErr}");
        }
        if ($httpCode !== 200) {
            throw new \RuntimeException(
                "OpenAI Chat API error HTTP {$httpCode}: " . ($response ?: '(no body)')
            );
        }

        $data = json_decode($response ?: '{}', true);
        return trim($data['choices'][0]['message']['content'] ?? 'Sorry, I could not generate a response. Please try again.');
    }

    // ── Context Builder ──────────────────────────────────────

    /**
     * Format retrieved flat rows into a readable text block for the LLM prompt.
     *
     * @param  array<int, array> $flats Flat rows from Supabase
     * @return string                   Formatted context string
     */
    private function buildContext(array $flats): string
    {
        if (empty($flats)) {
            return '';
        }

        $lines = [];
        foreach ($flats as $i => $flat) {
            $num       = $i + 1;
            $bhk       = $flat['bhk_type']       ?? 'N/A';
            $location  = $flat['location']        ?? 'N/A';
            $community = $flat['community_name']  ?? null;
            $rent      = $flat['rent']            ?? 'N/A';
            $sft       = $flat['sft']             ?? 'N/A';
            $facing    = $flat['facing']          ?? null;
            $furnish   = $flat['furnishing_type'] ?? null;
            $floor     = $flat['floor']           ?? null;
            $amenities = $flat['amenities']       ?? [];
            $notes     = $flat['notes']           ?? null;
            $flatNo    = $flat['flat_no']         ?? null;

            $locationLine = $community
                ? "{$num}. {$bhk}BHK in {$community}, {$location}"
                : "{$num}. {$bhk}BHK in {$location}";

            $parts = [
                $locationLine,
                "   Rent: ₹{$rent}/mo | Size: {$sft} sqft",
            ];

            if ($facing)  $parts[] = "   Facing: {$facing}";
            if ($furnish) $parts[] = "   Furnishing: {$furnish}";
            if ($floor)   $parts[] = "   Floor: {$floor}";
            if ($flatNo)  $parts[] = "   Flat No: {$flatNo}";

            if (is_array($amenities) && count($amenities) > 0) {
                $parts[] = "   Amenities: " . implode(', ', $amenities);
            }
            if ($notes) {
                $parts[] = "   Notes: {$notes}";
            }

            $lines[] = implode("\n", $parts);
        }

        return implode("\n\n", $lines);
    }
}
