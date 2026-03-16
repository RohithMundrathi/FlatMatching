<?php

declare(strict_types=1);

/**
 * diagnose_search.php — Debug tool to inspect raw similarity scores
 * from Supabase for a given query and agent.
 *
 * Usage:
 *   php diagnose_search.php "3BHK flats" <agent-uuid>
 *
 * Shows ALL flats returned by Supabase (with NO threshold) so you can see
 * the actual similarity scores and diagnose why results are being filtered out.
 */

require_once __DIR__ . '/config.php';
require_once __DIR__ . '/SessionInterface.php';
require_once __DIR__ . '/ConversationSession.php';
require_once __DIR__ . '/DbSession.php';
require_once __DIR__ . '/SupabaseRetrieval.php';
require_once __DIR__ . '/RagService.php';

$query   = $argv[1] ?? '3BHK flat';
$agentId = $argv[2] ?? DEFAULT_AGENT_ID;

if (empty($agentId)) {
    echo "Usage: php diagnose_search.php \"<query>\" <agent-uuid>\n";
    echo "Or set DEFAULT_AGENT_ID in your .env\n";
    exit(1);
}

echo "==========================================================\n";
echo "Query    : \"{$query}\"\n";
echo "Agent ID : {$agentId}\n";
echo "==========================================================\n\n";

$session   = new DbSession(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY);
$retrieval = new SupabaseRetrieval(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY);
$rag       = new RagService(OPENAI_API_KEY, $retrieval, $session);

echo "Generating embedding for query...\n";
$embedding = $rag->generateEmbedding($query);
echo "✅ Embedding generated (" . count($embedding) . " dims)\n\n";

// Call with NO threshold (0.0) and large topK to see ALL results
echo "Fetching top-20 results with NO similarity threshold (0.0)...\n\n";
$flats = $retrieval->searchFlats($embedding, $agentId, 20, 0.0);

if (empty($flats)) {
    echo "❌ NO RESULTS returned at all (even with 0.0 threshold).\n";
    echo "   Possible causes:\n";
    echo "   1. The agent_id has no flats in the DB\n";
    echo "   2. Flats exist but have NULL embeddings\n";
    echo "   3. The flats are marked available=false\n";
    exit(1);
}

echo sprintf("%-6s %-14s %-8s %-12s %s\n", "Score", "Flat ID (short)", "BHK", "Rent", "Location / Community");
echo str_repeat("-", 75) . "\n";

foreach ($flats as $f) {
    $score     = number_format((float)($f['similarity'] ?? 0) * 100, 1) . '%';
    $id        = substr($f['id'] ?? '-', 0, 8) . '..';
    $bhk       = $f['bhk_type'] ?? '?';
    $rent      = '₹' . ($f['rent'] ?? '?');
    $loc       = ($f['community_name'] ?? '') ? ($f['community_name'] . ', ' . $f['location']) : ($f['location'] ?? '?');
    echo sprintf("%-6s %-14s %-8s %-12s %s\n", $score, $id, $bhk . 'BHK', $rent, $loc);
}

echo "\n";
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n";
echo "Threshold breakdown:\n";
$count80 = count(array_filter($flats, fn($f) => ($f['similarity'] ?? 0) >= 0.80));
$count65 = count(array_filter($flats, fn($f) => ($f['similarity'] ?? 0) >= 0.65));
$count50 = count(array_filter($flats, fn($f) => ($f['similarity'] ?? 0) >= 0.50));
echo "  ≥ 80% : {$count80} flat(s) would match\n";
echo "  ≥ 65% : {$count65} flat(s) would match\n";
echo "  ≥ 50% : {$count50} flat(s) would match\n";
