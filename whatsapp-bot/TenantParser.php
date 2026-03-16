<?php

declare(strict_types=1);

/**
 * TenantParser.php
 *
 * Uses OpenAI to detect whether a WhatsApp message contains tenant requirements
 * and extracts them as structured data. Then calls the existing Supabase
 * `calculate_tenant_flat_matches` algorithm (via an intermediate tenant insert)
 * and returns only matches with score >= 80.
 *
 * ─── FLOW ────────────────────────────────────────────────────
 * User message detected as "tenant details"
 *   → OpenAI extracts: bhk_type, budget_min, budget_max, locations[], name, phone
 *   → Insert into `tenants` table (or upsert by phone)
 *   → Call Supabase RPC `find_matches_for_tenant` (already implemented)
 *   → Filter results to match_score >= 80
 *   → Format and return WhatsApp-friendly list
 * ─────────────────────────────────────────────────────────────
 */
class TenantParser
{
    private const OPENAI_API  = 'https://api.openai.com/v1';
    private const CHAT_MODEL  = 'gpt-4o-mini';

    /**
     * Score threshold for "good match" — same as your existing algorithm
     */
    private const MATCH_THRESHOLD = 80;

    private string $openAiKey;
    private string $supabaseUrl;
    private string $serviceRoleKey;

    public function __construct(string $openAiKey, string $supabaseUrl, string $serviceRoleKey)
    {
        $this->openAiKey      = $openAiKey;
        $this->supabaseUrl    = rtrim($supabaseUrl, '/');
        $this->serviceRoleKey = $serviceRoleKey;
    }

    // ── Intent Detection ─────────────────────────────────────

    /**
     * Returns true if the message looks like the user is providing tenant requirements.
     * Uses a lightweight keyword check + OpenAI for ambiguous cases.
     */
    public function isTenantRequirementMessage(string $message): bool
    {
        $lower = strtolower($message);

        // Explicitly check for generic exploration/listing queries first to bypass strict matching
        $explorationSignals = [
            // Show all / list all
            'all available', 'all flats', 'show all', 'list all', 'available flats',
            'give me', 'show me', 'what do you have', 'any options',

            // Inventory check
            'what is available', 'what are available', 'whats available',
            'anything available', 'any flats available', 'any properties',
            'current inventory', 'full list', 'complete list', 'entire list',
            'all properties', 'all listings', 'all units',

            // Casual / conversational
            'what do you have', 'what have you got', 'what can you show',
            'let me see', 'show everything', 'list everything',
            'send all', 'send me all', 'tell me all',

            // Vague intent
            'anything good', 'something good', 'best options',
            'top options', 'good flats', 'nice flats',
            'recommend something', 'suggest something', 'any suggestions',
            'any recommendations', 'what would you suggest',

            // Quick browse
            'browse', 'explore', 'options', 'listings',
            'inventory', 'catalogue', 'catalog',

            // Hindi / Hinglish (common from Indian agents)
            'kya hai', 'kuch hai', 'dikhao', 'dikha do', 'bata do',
            'koi flat hai', 'kuch dikhao', 'sab dikhao', 'sab batao',
            'available kya hai', 'kya available hai', 'list bhejo',
            'details bhejo', 'sab options', 'koi option hai',

            // Starting fresh
            'start', 'begin', 'hello', 'hi', 'hey',
            'good morning', 'good evening', 'good afternoon',
            'help', 'help me', 'what can you do',

            // Check / verify
            'any new listings', 'new flats', 'latest flats',
            'recently added', 'new arrivals', 'fresh listings',

            // Ownership type
            'any for rent', 'any for sale', 'rental flats',
            'flats for rent', 'flats for sale', 'buy flats', 'rent flats',

        ];

        foreach ($explorationSignals as $expl) {
            // If it's a generic "show me everything" or "show me all 3bhk" type query
            if (str_contains($lower, $expl) && !str_contains($lower, 'my budget') && !str_contains($lower, 'i need') && !str_contains($lower, 'looking for')) {
                return false; 
            }
        }

        // Quick keyword signals that suggest tenant details are being provided
        $signals = [
            'bhk', '1bhk', '2bhk', '3bhk', '4bhk',
            '1 bhk', '2 bhk', '3 bhk', '4 bhk',
            'studio', 'duplex', 'penthouse', 'villa',
            'single bedroom', 'double bedroom', 'triple bedroom',
            '1 bedroom', '2 bedroom', '3 bedroom', '4 bedroom',
            'on`e bhk', 'two bhk', 'three bhk', 'four bhk',
            'small flat', 'large flat', 'spacious flat',

            // Budget / Price
            'budget', 'under', 'below', 'above', 'within',
            'between', 'upto', 'up to', 'maximum', 'minimum',
            'per month', '/month', 'monthly rent', 'monthly budget',
            'rent', 'rental', 'rent range', 'rent budget',
            'affordable', 'cheap', 'low budget', 'high budget',
            'price range', 'price', 'cost', 'how much',

            // Price formats (Indian)
            'lakh', 'lakhs', 'lac', 'lacs', 'l',
            'crore', 'crores', 'cr',
            '₹', 'rs', 'inr',
            '10k', '20k', '25k', '30k', '40k', '50k',
            '60k', '70k', '80k', '90k', '1l', '2l',

            // Intent phrases
            'looking for', 'i am looking', 'i m looking',
            'need flat', 'need a flat', 'need an apartment',
            'want flat', 'want a flat', 'want an apartment',
            'searching for', 'search for', 'find me',
            'require', 'require a flat', 'requirement',
            'i need', 'we need', 'i want', 'we want',
            'book a flat', 'book flat', 'interested in',
            'looking to rent', 'looking to buy',
            'want to rent', 'want to buy',
            'need to rent', 'need to buy',

            // Family / Occupant type
            'family of', 'family', 'couple', 'couples',
            'bachelor', 'bachelors', 'bachelorette',
            'single occupant', 'two people', 'three people',
            'working professional', 'working professionals',
            'vegetarian', 'non vegetarian', 'veg only',
            'with kids', 'with children', 'with family',
            'newly married', 'joint family', 'nuclear family',

            // Move-in / Possession
            'move in', 'moving in', 'move-in',
            'ready to move', 'immediate possession',
            'when can i move', 'possession date',
            'available from', 'available immediately',
            'urgent', 'asap', 'immediately',
            'this month', 'next month', 'within a month',

            // Size / Area
            'sqft', 'sq ft', 'sq.ft', 'square feet', 'square foot',
            'area', 'carpet area', 'built up', 'super built up',
            'small', 'medium', 'large', 'spacious',

            // Floor preference
            'floor', 'ground floor', 'top floor', 'high floor',
            'low floor', 'first floor', 'second floor',
            'ground level', 'top level',

            // Facing / Direction
            'east facing', 'west facing', 'north facing', 'south facing',
            'east-facing', 'west-facing', 'north-facing', 'south-facing',
            'vastu', 'vaastu', 'vastu compliant',

            // Furnishing
            'furnished', 'unfurnished', 'semi furnished', 'fully furnished',
            'semi-furnished', 'fully-furnished', 'with furniture',
            'with ac', 'with bed', 'with sofa',
            'modular kitchen', 'with kitchen',

            // Amenities
            'parking', 'car parking', 'bike parking', 'covered parking',
            'lift', 'elevator', 'gym', 'swimming pool', 'club house',
            'security', '24/7 security', 'gated', 'gated community',
            'power backup', 'generator', 'water supply', 'borewell',
            'play area', 'garden', 'park', 'terrace',

            // Agent intro / context setting
            'my name is', 'this is', 'myself',
            'i am', 'i m', 'we are',
            'my client', 'my customer', 'my buyer',
            'client needs', 'customer needs', 'client is looking',

            // Location-specific (Hyderabad)
            'hyderabad', 'hyd',
            'banjara hills', 'jubilee hills', 'gachibowli',
            'hitech city', 'madhapur', 'kondapur', 'narsingi',
            'financial district', 'kokapet', 'manikonda',
            'kukatpally', 'miyapur', 'bachupally',
            'secunderabad', 'begumpet', 'somajiguda',
            'near', 'close to', 'around', 'in',

            // Hinglish specific intent
            'kitne ka', 'kitna rent', 'budget kya hai',
            'family ke liye', 'bachelor ke liye',
            'ek bhk', 'do bhk', 'teen bhk',
            'furnish', 'parking chahiye', 'lift chahiye',
            'kab milega', 'kab available', 'jaldi chahiye',
            'mujhe chahiye', 'humein chahiye', 'client ko chahiye',
            'east facing chahiye', 'ground floor chahiye',

        ];

        $matchCount = 0;
        foreach ($signals as $signal) {
            if (str_contains($lower, $signal)) {
                $matchCount++;
            }
        }

        // If 2+ signals matched, we're confident enough without an LLM call
        return $matchCount >= 2;
    }

    // ── Extraction ───────────────────────────────────────────

    /**
     * Extract structured tenant requirements from natural language.
     *
     * @return array|null  Structured tenant data, or null if extraction fails
     */
    public function extractTenantDetails(string $message): ?array
    {
        $systemPrompt = <<<PROMPT
You are a real estate data extraction assistant. Extract tenant flat requirements from the user's message.

Return ONLY a valid JSON object with these fields (omit fields not mentioned):
{
  "name": "string or null",
  "phone": "string or null (digits only, no spaces)",
  "bhk_type": 1-5 (integer) or null,        '1 bhk', '2 bhk', '3 bhk', '4 bhk',
            'studio', 'duplex', 'penthouse', 'villa',
            'single bedroom', 'double bedroom', 'triple bedroom',
            '1 bedroom', '2 bedroom', '3 bedroom', '4 bedroom',
            'on`e bhk', 'two bhk', 'three bhk', 'four bhk',
            'small flat', 'large flat', 'spacious flat',

            // Budget / Price
            'budget', 'under', 'below', 'above', 'within',
            'between', 'upto', 'up to', 'maximum', 'minimum',
            'per month', '/month', 'monthly rent', 'monthly budget',
            'rent', 'rental', 'rent range', 'rent budget',
            'affordable', 'cheap', 'low budget', 'high budget',
            'price range', 'price', 'cost', 'how much',

            // Price formats (Indian)
            'lakh', 'lakhs', 'lac', 'lacs', 'l',
            'crore', 'crores', 'cr',
            '₹', 'rs', 'inr',
            '10k', '20k', '25k', '30k', '40k', '50k',
            '60k', '70k', '80k', '90k', '1l', '2l',

            // Intent phrases
            'looking for', 'i am looking', 'i m looking',
            'need flat', 'need a flat', 'need an apartment',
            'want flat', 'want a flat', 'want an apartment',
            'searching for', 'search for', 'find me',
            'require', 'require a flat', 'requirement',
            'i need', 'we need', 'i want', 'we want',
            'book a flat', 'book flat', 'interested in',
            'looking to rent', 'looking to buy',
            'want to rent', 'want to buy',
            'need to rent', 'need to buy',

            // Family / Occupant type
            'family of', 'family', 'couple', 'couples',
            'bachelor', 'bachelors', 'bachelorette',
            'single occupant', 'two people', 'three people',
            'working professional', 'working professionals',
            'vegetarian', 'non vegetarian', 'veg only',
            'with kids', 'with children', 'with family',
            'newly married', 'joint family', 'nuclear family',

            // Move-in / Possession
            'move in', 'moving in', 'move-in',
            'ready to move', 'immediate possession',
            'when can i move', 'possession date',
            'available from', 'available immediately',
            'urgent', 'asap', 'immediately',
            'this month', 'next month', 'within a month',

            // Size / Area
            'sqft', 'sq ft', 'sq.ft', 'square feet', 'square foot',
            'area', 'carpet area', 'built up', 'super built up',
            'small', 'medium', 'large', 'spacious',

            // Floor preference
            'floor', 'ground floor', 'top floor', 'high floor',
            'low floor', 'first floor', 'second floor',
            'ground level', 'top level',

            // Facing / Direction
            'east facing', 'west facing', 'north facing', 'south facing',
            'east-facing', 'west-facing', 'north-facing', 'south-facing',
            'vastu', 'vaastu', 'vastu compliant',

            // Furnishing
            'furnished', 'unfurnished', 'semi furnished', 'fully furnished',
            'semi-furnished', 'fully-furnished', 'with furniture',
            'with ac', 'with bed', 'with sofa',
            'modular kitchen', 'with kitchen',

            // Amenities
            'parking', 'car parking', 'bike parking', 'covered parking',
            'lift', 'elevator', 'gym', 'swimming pool', 'club house',
            'security', '24/7 security', 'gated', 'gated community',
            'power backup', 'generator', 'water supply', 'borewell',
            'play area', 'garden', 'park', 'terrace',

            // Agent intro / context setting
            'my name is', 'this is', 'myself',
            'i am', 'i m', 'we are',
            'my client', 'my customer', 'my buyer',
            'client needs', 'customer needs', 'client is looking',

            // Location-specific (Hyderabad)
            'hyderabad', 'hyd',
            'banjara hills', 'jubilee hills', 'gachibowli',
            'hitech city', 'madhapur', 'kondapur', 'narsingi',
            'financial district', 'kokapet', 'manikonda',
            'kukatpally', 'miyapur', 'bachupally',
            'secunderabad', 'begumpet', 'somajiguda',
            'near', 'close to', 'around', 'in',

            // Hinglish specific intent
            'kitne ka', 'kitna rent', 'budget kya hai',
            'family ke liye', 'bachelor ke liye',
            'ek bhk', 'do bhk', 'teen bhk',
            'furnish', 'parking chahiye', 'lift chahiye',
            'kab milega', 'kab available', 'jaldi chahiye',
            'mujhe chahiye', 'humein chahiye', 'client ko chahiye',
            'east facing chahiye', 'ground floor chahiye',

  "budget_min": number or null (monthly rent in INR),
  "budget_max": number or null (monthly rent in INR),
  "preferred_locations": ["City/Area"] or [],
  "occupation": "string or null",
  "family_size": integer or null,
  "pet_friendly": true/false or null,
  "furnishing_preference": "Fully"|"Semi"|"Unfurnished"|"Any" or null,
  "move_in_date": "YYYY-MM-DD" or null,
  "sft_min": integer or null (minimum square feet needed),
  "tenant_type": "family"|"bachelors"|"any" or null
}

Rules:
- If the user says "under ₹20,000" → budget_max: 20000, budget_min: null
- If they say "15,000 to 20,000" → budget_min: 15000, budget_max: 20000
- BHK: "2BHK" → bhk_type: 2
- Return ONLY valid JSON, no markdown, no explanation
PROMPT;

        $payload = json_encode([
            'model'       => self::CHAT_MODEL,
            'messages'    => [
                ['role' => 'system', 'content' => $systemPrompt],
                ['role' => 'user',   'content' => $message],
            ],
            'max_tokens'  => 400,
            'temperature' => 0.1,
            'response_format' => ['type' => 'json_object'],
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
        curl_close($ch);

        if ($httpCode !== 200 || !$response) {
            return null;
        }

        $data    = json_decode($response, true);
        $content = $data['choices'][0]['message']['content'] ?? null;
        if (!$content) return null;

        $extracted = json_decode($content, true);
        return is_array($extracted) ? $extracted : null;
    }

    // ── Tenant Insert / Upsert ───────────────────────────────

    /**
     * Insert or update a tenant record in Supabase.
     * If a tenant with the same phone+agent_id already exists, update them.
     *
     * @param  array  $details   Extracted tenant data from extractTenantDetails()
     * @param  string $agentId   UUID of the scoping agent
     * @param  string $phone     WhatsApp sender phone (fallback for tenant phone)
     * @return string|null       The tenant UUID, or null on failure
     */
    public function upsertTenant(array $details, string $agentId, string $phone): ?string
    {
        // Build tenant row — map extracted fields to schema columns
        $tenantData = [
            'agent_id'            => $agentId,
            'name'                => $details['name'] ?? ('WhatsApp User ' . substr($phone, -4)),
            'phone'               => '+' . ltrim($details['phone'] ?? $phone, '+'),
            'bhk_type'            => $details['bhk_type']   ?? 2,   // default 2BHK if not specified
            'budget_min'          => $details['budget_min'] ?? 5000,
            'budget_max'          => $details['budget_max'] ?? 50000,
            'sft_min'             => $details['sft_min']    ?? 0,
            'sft_max'             => 99999, // open upper bound
            'occupation'          => $details['occupation'] ?? null,
            'family_size'         => $details['family_size'] ?? null,
            'pet_friendly'        => $details['pet_friendly'] ?? false,
            'preferred_locations' => $details['preferred_locations'] ?? [],
            'move_in_date'        => $details['move_in_date'] ?? null,
            'metadata'            => array_filter([
                'furnishing_preference' => $details['furnishing_preference'] ?? null,
                'tenant_type'           => $details['tenant_type'] ?? null,
                'source'                => 'whatsapp_bot',
            ]),
        ];

        // Try to find existing tenant by phone + agent_id
        $checkUrl = $this->supabaseUrl
            . '/rest/v1/tenants?select=id'
            . '&phone=eq.' . urlencode($tenantData['phone'])
            . '&agent_id=eq.' . urlencode($agentId)
            . '&limit=1';

        $ch = curl_init($checkUrl);
        curl_setopt_array($ch, [
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_HTTPHEADER     => $this->supabaseHeaders(),
            CURLOPT_TIMEOUT        => 10,
            CURLOPT_IPRESOLVE      => CURL_IPRESOLVE_V4,
            CURLOPT_TCP_KEEPALIVE  => 1,
            CURLOPT_ENCODING       => '',
        ]);
        $existing = json_decode(curl_exec($ch) ?: '[]', true);
        curl_close($ch);

        $existingId = $existing[0]['id'] ?? null;

        if ($existingId) {
            // UPDATE existing tenant
            $patchUrl = $this->supabaseUrl . '/rest/v1/tenants?id=eq.' . $existingId;
            $ch2 = curl_init($patchUrl);
            curl_setopt_array($ch2, [
                CURLOPT_RETURNTRANSFER => true,
                CURLOPT_CUSTOMREQUEST  => 'PATCH',
                CURLOPT_POSTFIELDS     => json_encode($tenantData),
                CURLOPT_HTTPHEADER     => array_merge(
                    $this->supabaseHeaders(),
                    ['Prefer: return=representation']
                ),
                CURLOPT_TIMEOUT        => 10,
                CURLOPT_IPRESOLVE      => CURL_IPRESOLVE_V4,
                CURLOPT_TCP_KEEPALIVE  => 1,
                CURLOPT_ENCODING       => '',
            ]);
            $updateResult = json_decode(curl_exec($ch2) ?: '[]', true);
            curl_close($ch2);
            return $updateResult[0]['id'] ?? $existingId;
        }

        // INSERT new tenant
        $insertUrl = $this->supabaseUrl . '/rest/v1/tenants';
        $ch3 = curl_init($insertUrl);
        curl_setopt_array($ch3, [
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_POST           => true,
            CURLOPT_POSTFIELDS     => json_encode($tenantData),
            CURLOPT_HTTPHEADER     => array_merge(
                $this->supabaseHeaders(),
                ['Prefer: return=representation']
            ),
            CURLOPT_TIMEOUT        => 10,
            CURLOPT_IPRESOLVE      => CURL_IPRESOLVE_V4,
            CURLOPT_TCP_KEEPALIVE  => 1,
            CURLOPT_ENCODING       => '',
        ]);
        $insertResult = json_decode(curl_exec($ch3) ?: '[]', true);
        curl_close($ch3);
        return $insertResult[0]['id'] ?? null;
    }

    // ── Matching ─────────────────────────────────────────────

    /**
     * Run the existing matching algorithm and return matches >= 80%.
     * Calls the RPC `find_matches_for_tenant` already in your Supabase schema.
     *
     * @param  string $tenantId  UUID of the tenant
     * @return array             Match results filtered to score >= MATCH_THRESHOLD
     */
    public function findStrongMatches(string $tenantId): array
    {
        $url = $this->supabaseUrl . '/rest/v1/rpc/find_matches_for_tenant';

        $ch = curl_init($url);
        curl_setopt_array($ch, [
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_POST           => true,
            CURLOPT_POSTFIELDS     => json_encode(['p_tenant_id' => $tenantId]),
            CURLOPT_HTTPHEADER     => array_merge(
                $this->supabaseHeaders(),
                ['Content-Type: application/json', 'Prefer: return=representation']
            ),
            CURLOPT_TIMEOUT        => 20,
            CURLOPT_IPRESOLVE      => CURL_IPRESOLVE_V4,
            CURLOPT_TCP_KEEPALIVE  => 1,
            CURLOPT_ENCODING       => '',
        ]);

        $response = curl_exec($ch);
        $httpCode = curl_getinfo($ch, CURLINFO_HTTP_CODE);
        curl_close($ch);

        if ($httpCode !== 200 || !$response) {
            // Fallback: try calculate_tenant_flat_matches
            return $this->calculateMatches($tenantId);
        }

        $matches = json_decode($response, true);
        if (!is_array($matches)) return [];

        // Filter to strong matches only (>= 80%)
        return array_filter(
            $matches,
            fn($m) => (float)($m['match_score'] ?? 0) >= self::MATCH_THRESHOLD
        );
    }

    /**
     * Fallback: call calculate_tenant_flat_matches if find_matches_for_tenant fails.
     */
    private function calculateMatches(string $tenantId): array
    {
        $url = $this->supabaseUrl . '/rest/v1/rpc/calculate_tenant_flat_matches';

        $ch = curl_init($url);
        curl_setopt_array($ch, [
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_POST           => true,
            CURLOPT_POSTFIELDS     => json_encode(['p_tenant_id' => $tenantId]),
            CURLOPT_HTTPHEADER     => array_merge(
                $this->supabaseHeaders(),
                ['Content-Type: application/json']
            ),
            CURLOPT_TIMEOUT        => 20,
            CURLOPT_IPRESOLVE      => CURL_IPRESOLVE_V4,
            CURLOPT_TCP_KEEPALIVE  => 1,
            CURLOPT_ENCODING       => '',
        ]);

        $response = curl_exec($ch);
        curl_close($ch);

        $matches = json_decode($response ?: '[]', true);
        if (!is_array($matches)) return [];

        return array_filter(
            $matches,
            fn($m) => (float)($m['match_score'] ?? 0) >= self::MATCH_THRESHOLD
        );
    }

    // ── Response Formatter ───────────────────────────────────

    /**
     * Turn matching results into a WhatsApp-friendly message.
     *
     * @param  array  $matches    Results from findStrongMatches()
     * @param  array  $details    Extracted tenant details (for context)
     * @return string             Formatted reply
     */
    public function formatMatchResults(array $matches, array $details): string
    {
        $matches = array_values($matches); // re-index after filter

        if (empty($matches)) {
            $loc = !empty($details['preferred_locations'])
                ? implode(', ', $details['preferred_locations'])
                : 'your area';

            return "😔 Sorry, no flats with *80%+ match* are available right now in {$loc}.\n\n"
                . "💡 Try:\n• Increasing your budget\n• Adding more locations\n• Changing BHK preference\n\n"
                . "I'll keep searching! You can also type *reset* to start a new search.";
        }

        $bhk = $details['bhk_type'] ?? '?';
        $lines = ["🏠 *Great news!* Found *" . count($matches) . " strong match(es)* for your {$bhk}BHK requirement:\n"];

        foreach ($matches as $i => $match) {
            $num       = $i + 1;
            $score     = round((float)($match['match_score'] ?? 0));
            $color     = match(true) {
                $score >= 90 => '🟢',
                $score >= 80 => '🟡',
                default      => '🔵',
            };
            $flatNo    = $match['flat_no']    ?? $match['flat_id'] ?? '';
            $location  = $match['location']   ?? $match['flat_location'] ?? 'N/A';
            $bhkFlat   = $match['bhk_type']   ?? $match['flat_bhk'] ?? '?';
            $rent      = $match['rent']        ?? $match['flat_rent'] ?? '?';
            $sft       = $match['sft']         ?? $match['flat_sft'] ?? null;
            $tier      = ucfirst($match['quality_tier'] ?? 'good');

            $line = "{$color} *{$num}. {$bhkFlat}BHK — {$location}*\n";
            $line .= "   💰 Rent: ₹{$rent}/mo";
            if ($sft)   $line .= " | 📐 {$sft} sqft";
            $line .= "\n   ✅ Match: {$score}% ({$tier})";
            if ($flatNo) $line .= "\n   🏷️ Flat No: {$flatNo}";

            // Show reasons if available
            if (!empty($match['match_reasons']) && is_array($match['match_reasons'])) {
                $reasons = array_slice($match['match_reasons'], 0, 3);
                $line .= "\n   📌 " . implode(', ', $reasons);
            }

            $lines[] = $line;
        }

        $lines[] = "\nReply with any question about these flats or *reset* for a new search! 😊";

        return implode("\n", $lines);
    }

    // ── Helpers ──────────────────────────────────────────────

    private function supabaseHeaders(): array
    {
        return [
            'Content-Type: application/json',
            'apikey: '         . $this->serviceRoleKey,
            'Authorization: Bearer ' . $this->serviceRoleKey,
        ];
    }
}
