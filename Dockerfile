# SearXNG publishes rolling releases. Pin a tag from
# https://hub.docker.com/r/searxng/searxng/tags and bump it to upgrade.
FROM docker.io/searxng/searxng:2026.12.12-24d2ed53d

# The image's entrypoint only writes a settings.yml if none exists, so these
# baked-in files are used as-is.
COPY --chown=977:977 settings.yml limiter.toml /etc/searxng/
COPY --chown=977:977 render_proxy.py /usr/local/searxng/render_proxy.py
COPY --chown=977:977 --chmod=755 render-start.sh /usr/local/searxng/render-start.sh

# Serve SearXNG through render_proxy.py, which sets the client IP from Render's
# True-Client-IP header. Fail the build if upstream's entrypoint changes.
RUN sed -i 's/granian searx\.webapp:app/granian render_proxy:app/' /usr/local/searxng/entrypoint.sh \
    && grep -q 'granian render_proxy:app' /usr/local/searxng/entrypoint.sh

ENTRYPOINT ["/usr/local/searxng/render-start.sh"]
