<?php

declare(strict_types=1);

/**
 * webhook.php — WhatsApp Business API Webhook Entry Point
 *
 * This is the single file your web server should expose publicly.
 * Point your Meta WhatsApp webhook URL to:  https://yourdomain.com/whatsapp-bot/webhook.php
 *
 * Handles:
 *   GET  → Webhook verification (hub.challenge echo)
 *   POST → Incoming message processing via the RAG pipeline
 */

// ── Bootstrap ────────────────────────────────────────────────
require_once __DIR__ . '/config.php';
require_once __DIR__ . '/DbSession.php';
require_once __DIR__ . '/SupabaseRetrieval.php';
require_once __DIR__ . '/WhatsAppSender.php';
require_once __DIR__ . '/RagService.php';

// Suppress HTML errors — output must be clean JSON or plain text
ini_set('display_errors', '0');
error_reporting(E_ALL);

set_exception_handler(function (\Throwable $e) {
    error_log('[WhatsApp Webhook] Uncaught: ' . $e->getMessage());
    http_response_code(500);
    exit;
});

// ── GET — Webhook Verification ───────────────────────────────
if ($_SERVER['REQUEST_METHOD'] === 'GET') {
    $mode      = $_GET['hub_mode']         ?? $_GET['hub.mode']          ?? '';
    $token     = $_GET['hub_verify_token'] ?? $_GET['hub.verify_token']  ?? '';
    $challenge = $_GET['hub_challenge']    ?? $_GET['hub.challenge']     ?? '';

    if ($mode === 'subscribe' && $token === WA_VERIFY_TOKEN) {
        http_response_code(200);
        echo $challenge;
    } else {
        http_response_code(403);
        echo 'Verification failed';
    }
    exit;
}

// ── POST — Process Incoming Messages ─────────────────────────
if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    http_response_code(405);
    exit;
}

// Always return 200 immediately so Meta doesn't retry
// (processing happens before the echo but after we buffer output)
http_response_code(200);
header('Content-Type: application/json');

$rawBody = file_get_contents('php://input');
$payload = json_decode($rawBody ?: '{}', true);

// Validate it's a WhatsApp Business Account event
if (($payload['object'] ?? '') !== 'whatsapp_business_account') {
    echo json_encode(['status' => 'ignored', 'reason' => 'not_waba_event']);
    exit;
}

// Extract the first message from the payload
$entry   = $payload['entry'][0]  ?? null;
$change  = $entry['changes'][0]  ?? null;
$value   = $change['value']      ?? null;
$message = $value['messages'][0] ?? null;

// Ignore non-text messages (images, audio, etc.)
if (!$message || ($message['type'] ?? '') !== 'text') {
    echo json_encode(['status' => 'ignored', 'reason' => 'non_text_message']);
    exit;
}

$from        = $message['from'] ?? '';          // e.g. "919876543210"
$messageText = trim($message['text']['body'] ?? '');
$phoneNumId  = $value['metadata']['phone_number_id'] ?? WA_PHONE_NUMBER_ID;

if ($from === '' || $messageText === '') {
    echo json_encode(['status' => 'ignored', 'reason' => 'empty_from_or_body']);
    exit;
}

// ── Resolve Agent ID ─────────────────────────────────────────
// AGENT-ONLY ARCHITECTURE:
// The `from` field is the agent's own registered WhatsApp number.
// We look it up in agent_phone_map to find their agent_id.
// Only registered, active agents get responses — all others are rejected.
try {
    $retrieval = new SupabaseRetrieval(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY);

    // Primary: look up by sender phone (agent-only mode)
    $agentId = $retrieval->findAgentBySenderPhone($from);

    // Fallback for dev/testing: use DEFAULT_AGENT_ID from .env
    if (empty($agentId)) {
        $agentId = DEFAULT_AGENT_ID ?: null;
    }

    if (empty($agentId)) {
        // Sender is not a registered agent — reject silently
        error_log("[WhatsApp Webhook] Unregistered sender: {$from}");
        // Optionally reply: "This service is for registered agents only."
        // (New WhatsApp Business Policy allows sending a rejection message)
        (new WhatsAppSender(WA_PHONE_NUMBER_ID, WA_ACCESS_TOKEN))
            ->send($from, "🔒 This bot is for registered agents only. Please contact support.");
        echo json_encode(['status' => 'ignored', 'reason' => 'unregistered_sender']);
        exit;
    }
} catch (\Throwable $e) {
    error_log('[WhatsApp Webhook] Agent lookup failed: ' . $e->getMessage());
    echo json_encode(['status' => 'error', 'reason' => 'agent_lookup_error']);
    exit;
}

// ── Handle Special Commands ───────────────────────────────────
// "reset" or "start over" clears the conversation history
$lowerText = strtolower(trim($messageText));
if (in_array($lowerText, ['reset', 'start over', 'clear', 'restart'], true)) {
    $session = new DbSession(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY);
    $session->clear($from);

    (new WhatsAppSender(WA_PHONE_NUMBER_ID, WA_ACCESS_TOKEN))
        ->send($from, "🔄 Conversation history cleared! How can I help you find a flat today?");

    echo json_encode(['status' => 'ok', 'action' => 'session_cleared']);
    exit;
}

// ── RAG Pipeline ─────────────────────────────────────────────
try {
    $session    = new DbSession(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY);
    $ragService = new RagService(
        OPENAI_API_KEY,
        $retrieval,
        $session,
        TOP_K_RESULTS,
        SUPABASE_URL,
        SUPABASE_SERVICE_ROLE_KEY
    );

    $reply = $ragService->answer($from, $agentId, $messageText);

} catch (\Throwable $e) {
    error_log('[WhatsApp Webhook] RAG pipeline error: ' . $e->getMessage());
    $reply = "Sorry, I'm having trouble right now 😔 Please try again in a moment.";
}

// ── Send Reply ───────────────────────────────────────────────
try {
    (new WhatsAppSender(WA_PHONE_NUMBER_ID, WA_ACCESS_TOKEN))->send($from, $reply);
} catch (\Throwable $e) {
    error_log('[WhatsApp Webhook] Failed to send message to ' . $from . ': ' . $e->getMessage());
}

echo json_encode(['status' => 'ok']);
exit;
