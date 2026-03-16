<?php

declare(strict_types=1);

/**
 * WhatsAppSender.php
 *
 * Sends text messages via the Meta WhatsApp Business Cloud API.
 * Docs: https://developers.facebook.com/docs/whatsapp/cloud-api/messages/text-messages
 */
class WhatsAppSender
{
    private const API_BASE = 'https://graph.facebook.com/v19.0';

    private string $phoneNumberId;
    private string $accessToken;

    public function __construct(string $phoneNumberId, string $accessToken)
    {
        $this->phoneNumberId = $phoneNumberId;
        $this->accessToken   = $accessToken;
    }

    /**
     * Send a plain text WhatsApp message.
     *
     * @param  string $to      Recipient phone in E.164 format (e.g., "919876543210")
     * @param  string $message Message body (max ~4096 chars for WhatsApp)
     * @throws \RuntimeException on API error
     */
    public function send(string $to, string $message): void
    {
        // Truncate to WhatsApp's limit just in case
        if (mb_strlen($message) > 4096) {
            $message = mb_substr($message, 0, 4090) . '…';
        }

        $url = self::API_BASE . '/' . $this->phoneNumberId . '/messages';

        $payload = json_encode([
            'messaging_product' => 'whatsapp',
            'recipient_type'    => 'individual',
            'to'                => $to,
            'type'              => 'text',
            'text'              => [
                'preview_url' => false,
                'body'        => $message,
            ],
        ]);

        $ch = curl_init($url);
        curl_setopt_array($ch, [
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_POST           => true,
            CURLOPT_POSTFIELDS     => $payload,
            CURLOPT_HTTPHEADER     => [
                'Content-Type: application/json',
                'Authorization: Bearer ' . $this->accessToken,
            ],
            CURLOPT_TIMEOUT => 15,
        ]);

        $response = curl_exec($ch);
        $httpCode = curl_getinfo($ch, CURLINFO_HTTP_CODE);
        $curlErr  = curl_error($ch);
        curl_close($ch);

        if ($curlErr) {
            throw new \RuntimeException("WhatsApp API cURL error: {$curlErr}");
        }

        if ($httpCode < 200 || $httpCode >= 300) {
            $body = is_string($response) ? $response : '(no body)';
            throw new \RuntimeException(
                "WhatsApp API returned HTTP {$httpCode}: {$body}"
            );
        }
    }
}
