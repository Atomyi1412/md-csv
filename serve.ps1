param(
  [int]$Port = 5173,
  [string]$Root = "."
)

$prefix = "http://localhost:$Port/"
Add-Type -AssemblyName System.Web -ErrorAction SilentlyContinue | Out-Null

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add($prefix)
try { $listener.Start() } catch { Write-Error "无法启动监听器: $_"; exit 1 }
Write-Host "Serving '$Root' on $prefix"

function Get-ContentType([string]$Path){
  switch ([System.IO.Path]::GetExtension($Path).ToLower()){
    '.html' { 'text/html; charset=utf-8' }
    '.htm'  { 'text/html; charset=utf-8' }
    '.css'  { 'text/css; charset=utf-8' }
    '.js'   { 'application/javascript; charset=utf-8' }
    '.json' { 'application/json; charset=utf-8' }
    '.svg'  { 'image/svg+xml' }
    '.png'  { 'image/png' }
    '.jpg'  { 'image/jpeg' }
    '.jpeg' { 'image/jpeg' }
    default { 'text/plain; charset=utf-8' }
  }
}

while ($true){
  try {
    $ctx = $listener.GetContext()
    $req = $ctx.Request
    $res = $ctx.Response

    $path = $req.Url.AbsolutePath.TrimStart('/')
    if ([string]::IsNullOrWhiteSpace($path)) { $path = 'index.html' }
    $path = [System.Web.HttpUtility]::UrlDecode($path)
    $full = Join-Path -Path $Root -ChildPath $path

    if (Test-Path $full -PathType Leaf){
      try {
        $bytes = [System.IO.File]::ReadAllBytes($full)
        $res.ContentType = Get-ContentType -Path $full
        $res.ContentLength64 = $bytes.Length
        $res.OutputStream.Write($bytes,0,$bytes.Length)
      } catch {
        $res.StatusCode = 500
        $msg = [Text.Encoding]::UTF8.GetBytes("500 Internal Server Error")
        $res.OutputStream.Write($msg,0,$msg.Length)
      }
    } else {
      $res.StatusCode = 404
      $msg = [Text.Encoding]::UTF8.GetBytes("404 Not Found")
      $res.OutputStream.Write($msg,0,$msg.Length)
    }
    $res.OutputStream.Close()
  } catch {
    Write-Host "Server error: $_" -ForegroundColor Red
  }
}