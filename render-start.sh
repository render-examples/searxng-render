#!/bin/sh
set -eu

# Links SearXNG generates (OpenSearch, image proxy, result pages) use this URL.
# Render sets RENDER_EXTERNAL_URL to the service's onrender.com URL. Set
# SEARXNG_BASE_URL yourself if you add a custom domain.
if [ -z "${SEARXNG_BASE_URL:-}" ] && [ -n "${RENDER_EXTERNAL_URL:-}" ]; then
    export SEARXNG_BASE_URL="${RENDER_EXTERNAL_URL%/}/"
fi

exec /usr/local/searxng/entrypoint.sh "$@"
