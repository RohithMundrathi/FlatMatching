<?php

declare(strict_types=1);

/**
 * test-chat.php — Development/Testing endpoint for the WhatsApp bot UI in web-react.
 * Let's agents test the chatbot using the `web-react` App.
 *
 * Handles:
 *   POST → simple JSON containing `message`, `phone` (identifier) and `agentId`
 */

require_once __DIR__ . '/config.php';
require_once __DIR__ . '/DbSession.php';
require_once __DIR__ . '/SupabaseRetrieval.php';
require_once __DIR__ . '/RagService.php';

// Enable CORS for testing from React dev server
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit;
}

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    http_response_code(405);
    exit;
}

header('Content-Type: application/json');

$rawBody = file_get_contents('php://input');
$payload = json_decode($rawBody ?: '{}', true);

$messageText = trim($payload['message'] ?? '');
$agentId = trim($payload['agentId'] ?? '');
$phone = trim($payload['phone'] ?? 'TEST-WEB-SESSION');

error_log(sprintf(
    "[test-chat] Request | agentId: '%s' | phone: '%s' | message: '%s'",
    $agentId ?: '(EMPTY!)',
    $phone,
    substr($messageText, 0, 80)
));

if ($messageText === '' || $agentId === '') {
    $missing = [];
    if ($messageText === '') $missing[] = 'message';
    if ($agentId === '') $missing[] = 'agentId';
    error_log('[test-chat] ⚠️  Missing required fields: ' . implode(', ', $missing));
    echo json_encode(['status' => 'error', 'reason' => 'missing_parameters', 'reply' => 'Please provide message and agentId.']);
    exit;
}

// ── Handle Special Commands ───────────────────────────────────
$lowerText = strtolower($messageText);
if (in_array($lowerText, ['reset', 'start over', 'clear', 'restart'], true)) {
    $session = new DbSession(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY);
    $session->clear($phone);

    echo json_encode(['status' => 'ok', 'reply' => '🔄 Conversation history cleared! How can I help you find a flat today?']);
    exit;
}

// ── RAG Pipeline ─────────────────────────────────────────────
$tStart = microtime(true);
try {
    $retrieval = new SupabaseRetrieval(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY);
    $session    = new DbSession(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY);
    $ragService = new RagService(
        OPENAI_API_KEY,
        $retrieval,
        $session,
        TOP_K_RESULTS,
        SUPABASE_URL,
        SUPABASE_SERVICE_ROLE_KEY
    );

    $reply = $ragService->answer($phone, $agentId, $messageText);

    $elapsed = round((microtime(true) - $tStart) * 1000);
    error_log("[test-chat] ✅ Done in {$elapsed}ms");
    
    echo json_encode(['status' => 'ok', 'reply' => $reply]);

} catch (\Throwable $e) {
    $elapsed = round((microtime(true) - $tStart) * 1000);
    error_log("[test-chat] ❌ RAG pipeline error in {$elapsed}ms: " . $e->getMessage());
    echo json_encode(['status' => 'error', 'reply' => "I'm having a little trouble processing that right now. 😔 Please try again in a moment!"]);
}

exit;
exit;
