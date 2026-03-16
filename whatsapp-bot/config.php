<?php

declare(strict_types=1);

/**
 * config.php — Environment loader and typed constants
 *
 * Usage:
 *   require_once __DIR__ . '/config.php';
 *   echo SUPABASE_URL;
 */

// ── Load .env ────────────────────────────────────────────────
$dotenvPath = __DIR__;
if (file_exists($dotenvPath . '/.env')) {
    $lines = file($dotenvPath . '/.env', FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES);
    foreach ($lines as $line) {
        $line = trim($line);
        if ($line === '' || str_starts_with($line, '#')) {
            continue;
        }
        [$key, $value] = array_pad(explode('=', $line, 2), 2, '');
        $key   = trim($key);
        $value = trim($value);
        // Strip surrounding quotes
        if (preg_match('/^"(.*)"$/', $value, $m) || preg_match("/^'(.*)'$/", $value, $m)) {
            $value = $m[1];
        }
        if (!empty($key) && !array_key_exists($key, $_ENV)) {
            $_ENV[$key] = $value;
            putenv("{$key}={$value}");
        }
    }
}

// ── Helper ───────────────────────────────────────────────────
function env(string $key, string $default = ''): string
{
    return $_ENV[$key] ?? getenv($key) ?: $default;
}

function requireEnv(string $key): string
{
    $val = env($key);
    if ($val === '') {
        throw new \RuntimeException("Missing required environment variable: {$key}");
    }
    return $val;
}

// ── Constants ────────────────────────────────────────────────
define('SUPABASE_URL',              rtrim(requireEnv('SUPABASE_URL'), '/'));
define('SUPABASE_SERVICE_ROLE_KEY', requireEnv('SUPABASE_SERVICE_ROLE_KEY'));
define('OPENAI_API_KEY',            requireEnv('OPENAI_API_KEY'));
define('WA_PHONE_NUMBER_ID',        requireEnv('WA_PHONE_NUMBER_ID'));
define('WA_ACCESS_TOKEN',           requireEnv('WA_ACCESS_TOKEN'));
define('WA_VERIFY_TOKEN',           requireEnv('WA_VERIFY_TOKEN'));
define('DEFAULT_AGENT_ID',          env('DEFAULT_AGENT_ID', ''));
define('SESSION_DIR',               env('SESSION_DIR', __DIR__ . '/sessions'));
define('TOP_K_RESULTS',             (int) env('TOP_K_RESULTS', '5'));

// Ensure session directory exists
if (!is_dir(SESSION_DIR)) {
    mkdir(SESSION_DIR, 0750, true);
}
