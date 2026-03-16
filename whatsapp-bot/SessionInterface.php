<?php

declare(strict_types=1);

/**
 * SessionInterface.php
 *
 * A common contract that both ConversationSession (file-based)
 * and DbSession (Supabase-backed) must satisfy so they can be
 * used interchangeably inside RagService.
 */
interface SessionInterface
{
    /** Load the conversation history for $phone. */
    public function load(string $phone): array;

    /** Append one message turn to the history. */
    public function append(string $phone, string $role, string $content): void;

    /** Clear all session data for $phone. */
    public function clear(string $phone): void;

    /** Save the current embedding + offset so the user can request more results. */
    public function savePagination(
        string $phone,
        array  $embedding,
        string $agentId,
        int    $lastOffset,
        int    $threshold = 0
    ): void;

    /** Retrieve the stored pagination cursor (null if none). */
    public function getPagination(string $phone): ?array;

    /** Advance the stored offset by $count items. */
    public function advancePagination(string $phone, int $count): void;

    /** Clear only the pagination cursor (new search). */
    public function clearPagination(string $phone): void;

    /** Atomic single-write update for history and pagination (bypasses fetch). */
    public function writeState(string $phone, ?string $agentId, array $history, ?array $pagination, ?string $lastMessage = null): void;
}
