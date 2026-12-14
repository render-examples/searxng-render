# SearXNG publishes rolling releases. Pin a tag from
# https://hub.docker.com/r/searxng/searxng/tags and bump it to upgrade.
FROM docker.io/searxng/searxng:2026.12.12-24d2ed53d

# The image's entrypoint only writes a settings.yml if none exists, so these
# baked-in files are used as-is.
COPY --chown=977:977 settings.yml limiter.toml /etc/searxng/
COPY --chown=977:977 --chmod=755 render-start.sh /usr/local/searxng/render-start.sh

ENTRYPOINT ["/usr/local/searxng/render-start.sh"]
