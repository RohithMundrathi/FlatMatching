<?php

declare(strict_types=1);

/**
 * SupabaseRetrieval.php
 *
 * Calls Supabase RPC `match_flats_by_embedding` to perform cosine-similarity
 * vector search, scoped to a specific agent and only available flats.
 *
 * The RPC is defined in 028_whatsapp_rag_setup.sql.
 */
class SupabaseRetrieval
{
    private string $supabaseUrl;
    private string $serviceRoleKey;

    public function __construct(string $supabaseUrl, string $serviceRoleKey)
    {
        $this->supabaseUrl    = rtrim($supabaseUrl, '/');
        $this->serviceRoleKey = $serviceRoleKey;
    }

    /**
     * Search flats using vector similarity.
     *
     * @param  float[] $embedding       1536-dim embedding vector
     * @param  string  $agentId         UUID of the agent (multi-tenant isolation)
     * @param  int     $topK            Number of results to return (TOP_K_RESULTS)
     * @param  float   $minSimilarity   Minimum cosine similarity 0.0–1.0 (0.80 = 80%)
     * @return array<int, array>         Flat records ordered by similarity DESC
     * @throws \RuntimeException         If the Supabase request fails
     */
    public function searchFlats(array $embedding, string $agentId, int $topK = 5, float $minSimilarity = 0.0): array
    {
        $url = $this->supabaseUrl . '/rest/v1/rpc/match_flats_by_embedding';

        $payload = json_encode([
            'query_embedding'  => $embedding,
            'p_agent_id'       => $agentId,
            'match_count'      => $topK,
            'p_min_similarity' => $minSimilarity,  // ← enforced in the DB subquery
        ]);

        $ch = curl_init($url);
        curl_setopt_array($ch, [
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_POST           => true,
            CURLOPT_POSTFIELDS     => $payload,
            CURLOPT_HTTPHEADER     => [
                'Content-Type: application/json',
                'apikey: '         . $this->serviceRoleKey,
                'Authorization: Bearer ' . $this->serviceRoleKey,
                'Prefer: return=representation',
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
            throw new \RuntimeException("Supabase cURL error: {$curlErr}");
        }

        if ($httpCode !== 200) {
            $body = is_string($response) ? $response : '(no body)';
            throw new \RuntimeException(
                "Supabase RPC returned HTTP {$httpCode}: {$body}"
            );
        }

        $data = json_decode($response ?: '[]', true);
        return is_array($data) ? $data : [];
    }

    /**
     * ── AGENT-ONLY ARCHITECTURE ──────────────────────────────
     * Look up an agent UUID using the SENDER'S phone number (`from`).
     *
     * Each registered agent has their own WhatsApp number stored
     * in `agent_phone_map.phone_number`. When an agent texts the bot,
     * their number appears as the `from` field in the webhook payload.
     *
     * Uses the `get_agent_by_phone` Supabase RPC for a single
     * normalised DB lookup (strips leading + automatically).
     *
     * Returns null if the phone is not registered or is inactive.
     */
    public function findAgentBySenderPhone(string $from): ?string
    {
        $url = $this->supabaseUrl . '/rest/v1/rpc/get_agent_by_phone';

        $ch = curl_init($url);
        curl_setopt_array($ch, [
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_POST           => true,
            CURLOPT_POSTFIELDS     => json_encode(['p_phone' => $from]),
            CURLOPT_HTTPHEADER     => [
                'Content-Type: application/json',
                'apikey: '         . $this->serviceRoleKey,
                'Authorization: Bearer ' . $this->serviceRoleKey,
            ],
            CURLOPT_TIMEOUT        => 10,
            CURLOPT_IPRESOLVE      => CURL_IPRESOLVE_V4,
            CURLOPT_TCP_KEEPALIVE  => 1,
            CURLOPT_ENCODING       => '',
        ]);

        $response = curl_exec($ch);
        $httpCode = curl_getinfo($ch, CURLINFO_HTTP_CODE);
        curl_close($ch);

        if ($httpCode !== 200 || !$response) return null;

        // The RPC returns a raw UUID scalar (quoted JSON string or null)
        $result = json_decode($response, true);
        return is_string($result) ? $result : null;
    }

    /**
     * Look up an agent UUID by their WhatsApp Phone Number ID.
     * Used for multi-number SaaS: each Business Number maps to one agent via wa_phone_map.
     * Returns null if not found.
     */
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
            CURLOPT_TIMEOUT        => 10,
            CURLOPT_IPRESOLVE      => CURL_IPRESOLVE_V4,
            CURLOPT_TCP_KEEPALIVE  => 1,
            CURLOPT_ENCODING       => '',
        ]);
        $rows = json_decode(curl_exec($ch) ?: '[]', true);
        curl_close($ch);
        return $rows[0]['agent_id'] ?? null;
    }

    /**
     * Look up an agent UUID by their phone number (fallback / legacy).
     * Returns null if not found.
     */
    public function findAgentByPhone(string $phone): ?string
    {
        // Normalise phone: strip leading +
        $normalised = ltrim($phone, '+');

        $url = $this->supabaseUrl
            . '/rest/v1/agents'
            . '?select=id'
            . '&phone=eq.%2B' . urlencode($normalised) // try with + prefix first
            . '&limit=1';

        $ch = curl_init($url);
        curl_setopt_array($ch, [
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_HTTPHEADER     => [
                'apikey: '         . $this->serviceRoleKey,
                'Authorization: Bearer ' . $this->serviceRoleKey,
            ],
            CURLOPT_TIMEOUT        => 10,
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

        $rows = json_decode($response, true);
        if (is_array($rows) && count($rows) > 0) {
            return $rows[0]['id'] ?? null;
        }

        // Retry without + prefix (some rows may store it differently)
        $url2 = $this->supabaseUrl
            . '/rest/v1/agents'
            . '?select=id'
            . '&phone=eq.' . urlencode($normalised)
            . '&limit=1';

        $ch2 = curl_init($url2);
        curl_setopt_array($ch2, [
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_HTTPHEADER     => [
                'apikey: '         . $this->serviceRoleKey,
                'Authorization: Bearer ' . $this->serviceRoleKey,
            ],
            CURLOPT_TIMEOUT        => 10,
            CURLOPT_IPRESOLVE      => CURL_IPRESOLVE_V4,
            CURLOPT_TCP_KEEPALIVE  => 1,
            CURLOPT_ENCODING       => '',
        ]);
        $response2 = curl_exec($ch2);
        curl_close($ch2);

        $rows2 = json_decode($response2 ?: '[]', true);
        return (is_array($rows2) && count($rows2) > 0) ? ($rows2[0]['id'] ?? null) : null;
    }
}
