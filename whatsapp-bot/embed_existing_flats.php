<?php
require_once __DIR__ . '/config.php';
require_once __DIR__ . '/RagService.php';
require_once __DIR__ . '/SupabaseRetrieval.php';

$rag = new RagService(OPENAI_API_KEY, new SupabaseRetrieval(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY), new ConversationSession(SESSION_DIR));

// Fetch all flats without embeddings
$ch = curl_init(SUPABASE_URL . '/rest/v1/flats?select=id,bhk_type,location,community_name,rent,sft,facing,furnishing_type,notes,amenities&embedding=is.null');
curl_setopt_array($ch, [
    CURLOPT_RETURNTRANSFER => true,
    CURLOPT_HTTPHEADER => ['apikey: ' . SUPABASE_SERVICE_ROLE_KEY, 'Authorization: Bearer ' . SUPABASE_SERVICE_ROLE_KEY],
]);
$flats = json_decode(curl_exec($ch), true);
curl_close($ch);

foreach ($flats as $flat) {
    $community = $flat['community_name'] ? "Community: {$flat['community_name']}. " : '';
    $facing    = $flat['facing'] ? "Facing: {$flat['facing']}. " : '';
    $furnish   = $flat['furnishing_type'] ? "Furnishing: {$flat['furnishing_type']}. " : '';
    $amenities = !empty($flat['amenities']) ? 'Amenities: ' . implode(', ', (array)$flat['amenities']) . '. ' : '';
    $text = "{$community}BHK: {$flat['bhk_type']}, Location: {$flat['location']}, Rent: ₹{$flat['rent']}/month, Size: {$flat['sft']} sqft. {$facing}{$furnish}{$amenities}{$flat['notes']}";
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