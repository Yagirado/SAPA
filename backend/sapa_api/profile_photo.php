<?php

header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, HEAD, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type');
header('Cache-Control: no-cache, must-revalidate');

$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';
if ($method === 'OPTIONS') {
    http_response_code(204);
    exit;
}

if ($method !== 'GET' && $method !== 'HEAD') {
    header('Allow: GET, HEAD, OPTIONS');
    http_response_code(405);
    exit;
}

$filename = $_GET['file'] ?? '';
$allowedExtensions = ['jpg', 'jpeg', 'png', 'webp'];
if (!is_string($filename)
    || $filename === ''
    || basename($filename) !== $filename
    || !preg_match('/\A[a-zA-Z0-9_-]+\.(?:jpg|jpeg|png|webp)\z/i', $filename)
) {
    http_response_code(400);
    exit;
}

$imagePath = __DIR__ . '/images/' . $filename;
if (!is_file($imagePath)) {
    http_response_code(404);
    exit;
}

$finfo = finfo_open(FILEINFO_MIME_TYPE);
$mime = $finfo ? finfo_file($finfo, $imagePath) : false;
if ($finfo) {
    finfo_close($finfo);
}

$allowedMimes = ['image/jpeg', 'image/png', 'image/webp'];
if (!is_string($mime) || !in_array($mime, $allowedMimes, true)) {
    http_response_code(415);
    exit;
}

header('Content-Type: ' . $mime);
header('Content-Length: ' . filesize($imagePath));
if ($method === 'GET') {
    readfile($imagePath);
}
