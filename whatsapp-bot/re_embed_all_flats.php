<?php

declare(strict_types=1);

/**
 * re_embed_all_flats.php
 *
 * Re-generates embeddings for ALL flats (not just unembedded ones).
 * Run this ONCE after changing the embedding text template so that
 * community_name, facing, and furnishing_type are included in the vector.
 *
 * Usage:
 *   php re_embed_all_flats.php
 */

require_once __DIR__ . '/config.php';
require_once __DIR__ . '/SessionInterface.php';
require_once __DIR__ . '/ConversationSession.php';
require_once __DIR__ . '/DbSession.php';
require_once __DIR__ . '/SupabaseRetrieval.php';
require_once __DIR__ . '/RagService.php';

$session = new DbSession(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY);
$rag     = new RagService(OPENAI_API_KEY, new SupabaseRetrieval(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY), $session);

// Fetch ALL flats (including those that already have an embedding, to regenerate)
$ch = curl_init(SUPABASE_URL . '/rest/v1/flats?select=id,bhk_type,location,community_name,rent,sft,facing,furnishing_type,notes,amenities');
curl_setopt_array($ch, [
    CURLOPT_RETURNTRANSFER => true,
    CURLOPT_HTTPHEADER     => [
        'apikey: '         . SUPABASE_SERVICE_ROLE_KEY,
        'Authorization: Bearer ' . SUPABASE_SERVICE_ROLE_KEY,
    ],
]);
$flats = json_decode(curl_exec($ch), true);
curl_close($ch);

if (empty($flats)) {
    echo "No flats found. Check SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY.\n";
    exit(1);
}

$total = count($flats);
echo "Found {$total} flat(s) to re-embed...\n\n";

foreach ($flats as $i => $flat) {
    $num       = $i + 1;
    $community = $flat['community_name'] ? "Community: {$flat['community_name']}. " : '';
    $facing    = $flat['facing']         ? "Facing: {$flat['facing']}. " : '';
    $furnish   = $flat['furnishing_type'] ? "Furnishing: {$flat['furnishing_type']}. " : '';
    $amenities = !empty($flat['amenities']) ? 'Amenities: ' . implode(', ', (array)$flat['amenities']) . '. ' : '';

    $text = "{$community}BHK: {$flat['bhk_type']}, Location: {$flat['location']}, Rent: ₹{$flat['rent']}/month, Size: {$flat['sft']} sqft. {$facing}{$furnish}{$amenities}{$flat['notes']}";

    echo "[{$num}/{$total}] Embedding flat {$flat['id']} ... ";

    try {
        $embedding = $rag->generateEmbedding($text);

        $patchCh = curl_init(SUPABASE_URL . '/rest/v1/flats?id=eq.' . $flat['id']);
        curl_setopt_array($patchCh, [
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_CUSTOMREQUEST  => 'PATCH',
            CURLOPT_POSTFIELDS     => json_encode(['embedding' => $embedding]),
            CURLOPT_HTTPHEADER => [
                'Content-Type: application/json',
                'apikey: '         . SUPABASE_SERVICE_ROLE_KEY,
                'Authorization: Bearer ' . SUPABASE_SERVICE_ROLE_KEY,
                'Prefer: return=minimal',
            ],
        ]);
        $patchResp = curl_exec($patchCh);
        $patchCode = curl_getinfo($patchCh, CURLINFO_HTTP_CODE);
        curl_close($patchCh);

        if ($patchCode >= 200 && $patchCode < 300) {
            echo "✅ Done\n";
        } else {
            echo "⚠️  Patch HTTP {$patchCode}: {$patchResp}\n";
        }
    } catch (\Throwable $e) {
        echo "❌ Error: " . $e->getMessage() . "\n";
    }

    // Small delay to avoid hitting OpenAI rate limits on large datasets
    if ($total > 10 && $num < $total) {
        usleep(200000); // 200ms delay
    }
}

echo "\n✅ Re-embedding complete! {$total} flat(s) processed.\n";
