<?php

declare(strict_types=1);

require_once __DIR__ . '/SessionInterface.php';

/**
 * DbSession.php
 *
 * Database-backed session manager — production-grade alternative to file sessions.
 * Stores conversation history + pagination state in the `agent_sessions` table.
 * Uses the Supabase `upsert_agent_session` RPC for atomic writes.
 *
 * Why DB sessions over file sessions on Hostinger?
 *   ✅ Survives PHP process restarts (no /tmp cleanup)
 *   ✅ Works on any server config (no filesystem permission issues)
 *   ✅ Easily cleaned up via SQL cron job
 *   ✅ Queryable for analytics (last_message, updated_at)
 *   ✅ Safe for concurrent requests (Supabase handles locking)
 */
class DbSession implements SessionInterface
{
    private const MAX_TURNS = 10;

    private string $supabaseUrl;
    private string $serviceRoleKey;

    public function __construct(string $supabaseUrl, string $serviceRoleKey)
    {
        $this->supabaseUrl    = rtrim($supabaseUrl, '/');
        $this->serviceRoleKey = $serviceRoleKey;
    }

    // ── History ───────────────────────────────────────────────

    /**
     * Load message history for a phone number.
     *
     * @return array<int, array{role: string, content: string}>
     */
    public function load(string $phone): array
    {
        $row = $this->fetchRow($phone);
        return $row['history'] ?? [];
    }

    /**
     * Append a message turn and persist to Supabase.
     */
    public function append(string $phone, string $role, string $content, ?string $agentId = null): void
    {
        $row     = $this->fetchRow($phone);
        $history = $row['history'] ?? [];
        $history[] = ['role' => $role, 'content' => $content];

        // Keep last MAX_TURNS
        if (count($history) > self::MAX_TURNS) {
            $history = array_slice($history, -self::MAX_TURNS);
        }

        $this->upsert($phone, $agentId ?? ($row['agent_id'] ?? null), $history, $row['pagination'] ?? null, $content);
    }

    /**
     * Save full history array.
     */
    public function save(string $phone, array $history, ?string $agentId = null): void
    {
        $row = $this->fetchRow($phone);
        $this->upsert($phone, $agentId ?? ($row['agent_id'] ?? null), $history, $row['pagination'] ?? null);
    }

    /**
     * Clear all session data for a phone number.
     */
    public function clear(string $phone): void
    {
        $url = $this->supabaseUrl . '/rest/v1/agent_sessions?phone=eq.' . urlencode($phone);
        $ch  = curl_init($url);
        curl_setopt_array($ch, [
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_CUSTOMREQUEST  => 'DELETE',
            CURLOPT_HTTPHEADER     => $this->headers(),
            CURLOPT_TIMEOUT        => 10,
            CURLOPT_IPRESOLVE      => CURL_IPRESOLVE_V4,
            CURLOPT_TCP_KEEPALIVE  => 1,
            CURLOPT_ENCODING       => '',
        ]);
        curl_exec($ch);
        curl_close($ch);
    }

    // ── Pagination State ──────────────────────────────────────

    /**
     * Save the pagination cursor for a search result set.
     */
    public function savePagination(string $phone, array $embedding, string $agentId, int $lastOffset, int $threshold = 0): void
    {
        $row        = $this->fetchRow($phone);
        $pagination = [
            'query_embedding' => $embedding,
            'agent_id'        => $agentId,
            'last_offset'     => $lastOffset,
            'threshold'       => $threshold,
        ];
        $this->upsert($phone, $agentId, $row['history'] ?? [], $pagination);
    }

    /**
     * Retrieve the pagination cursor.
     */
    public function getPagination(string $phone): ?array
    {
        return $this->fetchRow($phone)['pagination'] ?? null;
    }

    /**
     * Advance the pagination offset by $count.
     */
    public function advancePagination(string $phone, int $count): void
    {
        $row = $this->fetchRow($phone);
        if (isset($row['pagination']['last_offset'])) {
            $row['pagination']['last_offset'] += $count;
            $this->upsert($phone, $row['agent_id'] ?? null, $row['history'] ?? [], $row['pagination']);
        }
    }

    /**
     * Clear only the pagination cursor.
     */
    public function clearPagination(string $phone): void
    {
        $row = $this->fetchRow($phone);
        $this->upsert($phone, $row['agent_id'] ?? null, $row['history'] ?? [], null);
    }

    /**
     * Atomic single-write update for history and pagination (bypasses fetch).
     */
    public function writeState(string $phone, ?string $agentId, array $history, ?array $pagination, ?string $lastMessage = null): void
    {
        // Limit history size to MAX_TURNS just in case
        if (count($history) > self::MAX_TURNS) {
            $history = array_slice($history, -self::MAX_TURNS);
        }
        $this->upsert($phone, $agentId, $history, $pagination, $lastMessage);
    }

    // ── Private ───────────────────────────────────────────────

    /**
     * Fetch the full session row from Supabase.
     */
    private function fetchRow(string $phone): array
    {
        $url = $this->supabaseUrl
            . '/rest/v1/agent_sessions?phone=eq.' . urlencode($phone)
            . '&select=history,pagination,agent_id,last_message'
            . '&limit=1';

        $ch = curl_init($url);
        curl_setopt_array($ch, [
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_HTTPHEADER     => $this->headers(),
            CURLOPT_TIMEOUT        => 10,
            CURLOPT_IPRESOLVE      => CURL_IPRESOLVE_V4,
            CURLOPT_TCP_KEEPALIVE  => 1,
            CURLOPT_ENCODING       => '',
        ]);
        $response = curl_exec($ch);
        curl_close($ch);

        $rows = json_decode($response ?: '[]', true);
        if (empty($rows)) return [];

        $row = $rows[0];
        // Supabase returns jsonb as string when fetched via REST — decode if needed
        if (is_string($row['history'])) {
            $row['history'] = json_decode($row['history'], true) ?? [];
        }
        if (is_string($row['pagination'])) {
            $row['pagination'] = json_decode($row['pagination'], true);
        }
        return $row;
    }

    /**
     * Upsert a session row via the Supabase upsert_agent_session RPC.
     */
    private function upsert(string $phone, ?string $agentId, array $history, ?array $pagination, ?string $lastMsg = null): void
    {
        $url = $this->supabaseUrl . '/rest/v1/rpc/upsert_agent_session';

        $payload = json_encode([
            'p_phone'      => $phone,
            'p_agent_id'   => $agentId,
            'p_history'    => $history,
            'p_pagination' => $pagination,
            'p_last_msg'   => $lastMsg,
        ]);

        $ch = curl_init($url);
        curl_setopt_array($ch, [
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_POST           => true,
            CURLOPT_POSTFIELDS     => $payload,
            CURLOPT_HTTPHEADER     => $this->headers(),
            CURLOPT_TIMEOUT        => 10,
            CURLOPT_IPRESOLVE      => CURL_IPRESOLVE_V4,
            CURLOPT_TCP_KEEPALIVE  => 1,
            CURLOPT_ENCODING       => '',
        ]);
        curl_exec($ch);
        curl_close($ch);
    }

    private function headers(): array
    {
        return [
            'Content-Type: application/json',
            'apikey: '         . $this->serviceRoleKey,
            'Authorization: Bearer ' . $this->serviceRoleKey,
        ];
    }
}
