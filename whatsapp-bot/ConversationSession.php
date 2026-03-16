<?php

declare(strict_types=1);

require_once __DIR__ . '/SessionInterface.php';

/**
 * ConversationSession.php
 *
 * Stores per-user conversation history AND pagination state as JSON files.
 * Keyed by the sender's phone number (sanitised to alphanumeric).
 *
 * ── Data structure stored per session file ───────────────────
 * {
 *   "history": [                         ← OpenAI message history
 *     {"role": "user",      "content": "..."},
 *     {"role": "assistant", "content": "..."}
 *   ],
 *   "pagination": {                      ← Last result-set for "show more"
 *     "query_embedding": [...],          ← Original embedding vector
 *     "agent_id":        "uuid",
 *     "last_offset":     5,              ← How many results already shown
 *     "threshold":       80              ← Min match score in use
 *   }
 * }
 */
class ConversationSession implements SessionInterface
{
    private const MAX_TURNS = 10; // keep last 10 messages (5 user/assistant pairs)

    private string $sessionDir;

    public function __construct(string $sessionDir)
    {
        $this->sessionDir = rtrim($sessionDir, '/');
        if (!is_dir($this->sessionDir)) {
            mkdir($this->sessionDir, 0750, true);
        }
    }

    // ── History ───────────────────────────────────────────────

    /**
     * Load full session data (history + pagination state).
     */
    private function loadRaw(string $phone): array
    {
        $path = $this->filePath($phone);
        if (!file_exists($path)) {
            return ['history' => [], 'pagination' => null];
        }
        $raw  = file_get_contents($path);
        $data = json_decode($raw ?: '{}', true);
        // Support legacy format (plain array = history only, no pagination)
        if (is_array($data) && isset($data[0]['role'])) {
            return ['history' => $data, 'pagination' => null];
        }
        return is_array($data) ? $data : ['history' => [], 'pagination' => null];
    }

    /**
     * Load message history for a phone number.
     *
     * @return array<int, array{role: string, content: string}>
     */
    public function load(string $phone): array
    {
        return $this->loadRaw($phone)['history'] ?? [];
    }

    /**
     * Append a message to the history and persist.
     *
     * @param string $role    'user' | 'assistant' | 'system'
     * @param string $content Message text
     */
    public function append(string $phone, string $role, string $content): void
    {
        $raw               = $this->loadRaw($phone);
        $history           = $raw['history'] ?? [];
        $history[]         = ['role' => $role, 'content' => $content];

        // Trim to MAX_TURNS (keep newest)
        if (count($history) > self::MAX_TURNS) {
            $history = array_slice($history, -self::MAX_TURNS);
        }

        $raw['history'] = $history;
        $this->saveRaw($phone, $raw);
    }

    /**
     * Persist history for a phone number (legacy interface kept for compatibility).
     *
     * @param array<int, array{role: string, content: string}> $history
     */
    public function save(string $phone, array $history): void
    {
        $raw            = $this->loadRaw($phone);
        $raw['history'] = $history;
        $this->saveRaw($phone, $raw);
    }

    /**
     * Clear all session data (history + pagination) for a phone number.
     */
    public function clear(string $phone): void
    {
        $path = $this->filePath($phone);
        if (file_exists($path)) {
            unlink($path);
        }
    }

    // ── Pagination State ──────────────────────────────────────

    /**
     * Save the pagination cursor for a search result set.
     * Called after returning the first page of RAG results.
     *
     * @param array  $embedding   The original query embedding (float[])
     * @param string $agentId     The scoping agent UUID
     * @param int    $lastOffset  How many results have already been shown
     * @param int    $threshold   Min match score threshold (0-100)
     */
    public function savePagination(
        string $phone,
        array  $embedding,
        string $agentId,
        int    $lastOffset,
        int    $threshold = 0
    ): void {
        $raw                = $this->loadRaw($phone);
        $raw['pagination']  = [
            'query_embedding' => $embedding,
            'agent_id'        => $agentId,
            'last_offset'     => $lastOffset,
            'threshold'       => $threshold,
        ];
        $this->saveRaw($phone, $raw);
    }

    /**
     * Retrieve the pagination cursor. Returns null if no prior search exists.
     *
     * @return array{query_embedding: float[], agent_id: string, last_offset: int, threshold: int}|null
     */
    public function getPagination(string $phone): ?array
    {
        return $this->loadRaw($phone)['pagination'] ?? null;
    }

    /**
     * Advance the pagination offset by $count items.
     */
    public function advancePagination(string $phone, int $count): void
    {
        $raw = $this->loadRaw($phone);
        if (isset($raw['pagination']['last_offset'])) {
            $raw['pagination']['last_offset'] += $count;
        }
        $this->saveRaw($phone, $raw);
    }

    /**
     * Clear only the pagination cursor (e.g. when a new search begins).
     */
    public function clearPagination(string $phone): void
    {
        $raw               = $this->loadRaw($phone);
        $raw['pagination'] = null;
        $this->saveRaw($phone, $raw);
    }

    /**
     * Atomic single-write update for history and pagination (bypasses fetch).
     */
    public function writeState(string $phone, ?string $agentId, array $history, ?array $pagination, ?string $lastMessage = null): void
    {
        // Limit history size to MAX_TURNS
        if (count($history) > self::MAX_TURNS) {
            $history = array_slice($history, -self::MAX_TURNS);
        }
        $raw = [
            'history'    => $history,
            'pagination' => $pagination,
        ];
        $this->saveRaw($phone, $raw);
    }

    // ── Private ───────────────────────────────────────────────

    private function saveRaw(string $phone, array $data): void
    {
        file_put_contents(
            $this->filePath($phone),
            json_encode($data, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE),
            LOCK_EX
        );
    }

    private function filePath(string $phone): string
    {
        $safe = preg_replace('/[^a-z0-9]/i', '_', $phone);
        return $this->sessionDir . '/' . $safe . '.json';
    }
}
