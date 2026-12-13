param(
  [string]$SupabaseUrl = "",
  [string]$SupabaseAnonKey = "",
  [string]$FlutterBin = "flutter"
)

$ErrorActionPreference = "Stop"

$argsList = @("build", "web", "--release", "--base-href", "/app/")
if ($SupabaseUrl -ne "") {
  $argsList += "--dart-define=SUPABASE_URL=$SupabaseUrl"
}
if ($SupabaseAnonKey -ne "") {
  $argsList += "--dart-define=SUPABASE_ANON_KEY=$SupabaseAnonKey"
}

Write-Host "Building Flutter Web app at /app/ ..."
& $FlutterBin @argsList
if ($LASTEXITCODE -ne 0) {
  exit $LASTEXITCODE
}

$dist = "build\dist"
if (Test-Path $dist) {
  Remove-Item -Recurse -Force $dist
}
New-Item -ItemType Directory -Path "$dist\app" -Force | Out-Null

# 1. Copy compiled Flutter Web app into build/dist/app/
Copy-Item -Recurse -Force "build\web\*" "$dist\app\"

# 2. Copy native taste-skill landing page to site root build/dist/
Copy-Item -Recurse -Force "landing\*" "$dist\"

# 3. Copy static SEO pages and root metadata to build/dist/
foreach ($folder in @("papers", "subjects", "icons")) {
  if (Test-Path "web\$folder") {
    Copy-Item -Recurse -Force "web\$folder" "$dist\$folder"
  }
}
foreach ($file in @("favicon.ico", "favicon.svg", "favicon.png", "manifest.json", "og-image.png", "robots.txt", "sitemap.xml", "_headers", "_redirects")) {
  if (Test-Path "web\$file") {
    Copy-Item -Force "web\$file" "$dist\$file"
  }
}

Write-Host "Done! Deploy directory ready at build\dist"
