#!/usr/bin/env bash
set -euo pipefail

ARGS=("build" "web" "--release" "--base-href" "/app/")
if [[ -n "${SUPABASE_URL:-}" ]]; then
  ARGS+=("--dart-define=SUPABASE_URL=${SUPABASE_URL}")
fi
if [[ -n "${SUPABASE_ANON_KEY:-}" ]]; then
  ARGS+=("--dart-define=SUPABASE_ANON_KEY=${SUPABASE_ANON_KEY}")
fi

echo "Building Flutter Web app at /app/ ..."
flutter "${ARGS[@]}"

DIST="build/dist"
rm -rf "${DIST}"
mkdir -p "${DIST}/app"

# 1. Copy compiled Flutter Web app into build/dist/app/
cp -R build/web/* "${DIST}/app/"

# 2. Copy native landing page into build/dist/
cp -R landing/* "${DIST}/"

# 3. Copy static SEO pages and root metadata into build/dist/
for dir in papers subjects icons; do
  if [[ -d "web/${dir}" ]]; then
    cp -R "web/${dir}" "${DIST}/${dir}"
  fi
done

for file in favicon.ico favicon.svg favicon.png manifest.json og-image.png robots.txt sitemap.xml _headers _redirects; do
  if [[ -f "web/${file}" ]]; then
    cp "web/${file}" "${DIST}/${file}"
  fi
done

echo "Done! Deploy directory ready at ${DIST}"
