"""Give SearXNG the visitor's real IP on Render.

Render's proxy passes along any X-Forwarded-For header a visitor sends, so a
visitor could claim a private-network address and skip the limiter. Render
does set True-Client-IP itself, so copy that into X-Forwarded-For, which is
the header SearXNG reads.

Requests from other services on the private network don't go through Render's
proxy and carry neither header; SearXNG then uses the caller's 10.x address.
"""

from searx.webapp import app as searxng_app

# Fallback for a request that came through a proxy but has no True-Client-IP.
# It isn't a private address, so the limiter applies to it. (RFC 6666 discard
# prefix, which SearXNG itself uses for "unknown".)
UNKNOWN_CLIENT = "100::"


def app(environ, start_response):
    true_client_ip = environ.pop("HTTP_TRUE_CLIENT_IP", "").strip()
    environ.pop("HTTP_X_REAL_IP", None)
    if true_client_ip:
        environ["HTTP_X_FORWARDED_FOR"] = true_client_ip
    elif "HTTP_X_FORWARDED_FOR" in environ:
        environ["HTTP_X_FORWARDED_FOR"] = UNKNOWN_CLIENT
    return searxng_app(environ, start_response)
