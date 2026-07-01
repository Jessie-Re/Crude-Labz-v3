param(
    [int]$Port = 8000,
    [string]$Root = (Get-Location).Path
)

function Get-LocalIPv4 {
    $addresses = [System.Net.Dns]::GetHostAddresses([System.Net.Dns]::GetHostName())
    foreach ($addr in $addresses) {
        if ($addr.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetwork -and -not $addr.IsLoopback) {
            return $addr.IPAddressToString
        }
    }
    return "127.0.0.1"
}

function Get-ContentType {
    param([string]$ext)
    switch ($ext.ToLower()) {
        '.html' { return 'text/html; charset=utf-8' }
        '.htm'  { return 'text/html; charset=utf-8' }
        '.js'   { return 'application/javascript; charset=utf-8' }
        '.css'  { return 'text/css; charset=utf-8' }
        '.json' { return 'application/json; charset=utf-8' }
        '.png'  { return 'image/png' }
        '.jpg'  { return 'image/jpeg' }
        '.jpeg' { return 'image/jpeg' }
        '.gif'  { return 'image/gif' }
        '.svg'  { return 'image/svg+xml' }
        '.ico'  { return 'image/x-icon' }
        '.txt'  { return 'text/plain; charset=utf-8' }
        default { return 'application/octet-stream' }
    }
}

$localIp = Get-LocalIPv4
$listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Any, $Port)
$listener.Start()
Write-Host "Serving content from: $Root"
Write-Host "Open this URL from your phone/browser: http://$localIp:$Port/"
Write-Host "Press Ctrl+C to stop the server."

while ($true) {
    try {
        $client = $listener.AcceptTcpClient()
        $stream = $client.GetStream()
        $reader = New-Object System.IO.StreamReader($stream, [System.Text.Encoding]::ASCII)
        $writer = New-Object System.IO.StreamWriter($stream, [System.Text.Encoding]::ASCII)
        $writer.AutoFlush = $true

        $requestLine = $reader.ReadLine()
        if (-not $requestLine) {
            $client.Close()
            continue
        }

        $requestParts = $requestLine -split ' '
        if ($requestParts.Length -lt 2) {
            $client.Close()
            continue
        }

        $rawPath = $requestParts[1]
        $safePath = [System.Uri]::UnescapeDataString($rawPath).Split('?')[0]
        if ($safePath -eq '/' -or [string]::IsNullOrEmpty($safePath)) {
            $safePath = '/index.html'
        }

        $relativePath = $safePath.TrimStart('/') -replace '/','\\'
        $filePath = Join-Path $Root $relativePath
        $filePath = [System.IO.Path]::GetFullPath($filePath)

        if (-not $filePath.StartsWith([System.IO.Path]::GetFullPath($Root), [System.StringComparison]::OrdinalIgnoreCase)) {
            $writer.WriteLine('HTTP/1.1 403 Forbidden')
            $writer.WriteLine('Content-Length: 0')
            $writer.WriteLine('Connection: close')
            $writer.WriteLine('')
            $client.Close()
            continue
        }

        if (-not (Test-Path $filePath -PathType Leaf)) {
            $writer.WriteLine('HTTP/1.1 404 Not Found')
            $writer.WriteLine('Content-Type: text/plain; charset=utf-8')
            $writer.WriteLine('Connection: close')
            $writer.WriteLine('')
            $writer.WriteLine('404 Not Found')
            $client.Close()
            continue
        }

        $bytes = [System.IO.File]::ReadAllBytes($filePath)
        $contentType = Get-ContentType ([System.IO.Path]::GetExtension($filePath))

        $writer.WriteLine('HTTP/1.1 200 OK')
        $writer.WriteLine("Content-Type: $contentType")
        $writer.WriteLine("Content-Length: $($bytes.Length)")
        $writer.WriteLine('Connection: close')
        $writer.WriteLine('')
        $writer.Flush()
        $stream.Write($bytes, 0, $bytes.Length)
        $stream.Flush()
        $client.Close()
    } catch {
        Write-Host "Server error: $_"
    }
}
