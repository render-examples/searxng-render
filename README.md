# SearXNG on Render

Deploy [SearXNG](https://github.com/searxng/searxng) to Render with one click. SearXNG is a free, open-source metasearch engine. It sends your query to Google, Bing, DuckDuckGo, Wikipedia and dozens of other engines, then merges the results, without tracking or profiling you. It also has a JSON API, which makes it a popular web-search backend for AI tools such as Open WebUI, LibreChat and MCP servers.

[![Deploy to Render](https://render.com/images/deploy-to-render-button.svg)](https://render.com/deploy?repo=https://github.com/render-examples/searxng-render)

## What gets deployed

| Resource | Type | Plan | Purpose |
| --- | --- | --- | --- |
| `searxng` | Web service (Docker) | Starter | Search UI, JSON API and image proxy. Uses about 110 MB of memory. |
| `searxng-valkey` | Key Value | Starter | Rate-limit counters for the limiter. Nothing here needs to persist. |

SearXNG stores no data of its own, so there's no disk or database.

## Deploy

1. Click **Deploy to Render**, then **Deploy Blueprint**. No values are needed up front. The first deploy takes a few minutes.
2. Open the `searxng` service's URL and search.

## Who can use it

The template sets SearXNG up for two kinds of users:

- **People, over the internet.** Anyone with the URL can search in a browser. SearXNG's [limiter](https://docs.searxng.org/admin/searx.limiter.html) is on, so the instance can't easily be used as a free search API by bots and scrapers. It blocks script clients such as `curl`, `python-requests` and `Go-http-client`, and limits each IP address to 15 searches in 20 seconds and 150 in 10 minutes.
- **Your other Render services, over the private network.** Services in the same workspace and region reach SearXNG at its internal address. Those requests skip the limiter, so AI tools can call the JSON API freely. Find the address on the `searxng` service's page under **Connect** > **Internal**. It looks like `http://searxng-xxxx:8080`.

### How the private network bypass stays private

`limiter.toml` lets requests from Render's private network (`10.0.0.0/8`) skip the limiter. That's only safe if visitors can't pretend to come from a 10.x address.

Render's proxy passes along any `X-Forwarded-For` header a visitor sends. In testing, a request with a forged `X-Forwarded-For: 10.1.2.3` got around the limiter with upstream's setup. So this template serves SearXNG through a small wrapper, `render_proxy.py`, which takes the visitor's IP from the `True-Client-IP` header instead. Render's edge sets that header, and a forged one is replaced. The wrapper also discards `X-Real-IP`. Private-network requests carry neither header, so SearXNG sees the caller's 10.x address.

If you put another proxy or a CDN in front of the service, test that a forged `X-Forwarded-For` or `True-Client-IP` doesn't change the IP SearXNG reports. Search for `ip` to see it.

## Connect AI tools

All of these call SearXNG's JSON API at `/search?q=...&format=json` over the private network. Replace `http://searxng-xxxx:8080` with your service's internal address.

**Open WebUI.** Set these environment variables on the Open WebUI service, or set the same values in **Admin Panel** > **Settings** > **Web Search**:

```
ENABLE_WEB_SEARCH=true
WEB_SEARCH_ENGINE=searxng
SEARXNG_QUERY_URL=http://searxng-xxxx:8080/search
```

**LibreChat.** Set `SEARXNG_INSTANCE_URL=http://searxng-xxxx:8080` on the LibreChat service. In `librechat.yaml`, set `searxngInstanceUrl: '${SEARXNG_INSTANCE_URL}'` under `webSearch`. Also add `searxng-xxxx:8080` to `webSearch.allowedAddresses`, because LibreChat blocks requests to private addresses unless they're listed.

**Scripts and MCP servers on Render.** Request `http://searxng-xxxx:8080/search?q=your+query&format=json`. The response has `results`, `answers`, `suggestions` and `infoboxes` arrays.

**Tools running outside Render**, such as a desktop AI app on your laptop, are treated like any other internet visitor and get blocked by the limiter. To allow one, add its public IP address to `pass_ip` in `limiter.toml`. Don't turn the limiter off: an open SearXNG instance gets found and used by scrapers quickly, and the search engines then block your service's IP.

## Configuration

SearXNG reads `settings.yml` and `limiter.toml` from this repo. The Dockerfile copies them into the image. Anything not set in `settings.yml` uses [upstream's defaults](https://docs.searxng.org/admin/settings/), because `use_default_settings: true` is set. To change engines, the UI theme, safe search and so on, edit `settings.yml` and push.

Environment variables on the `searxng` service:

| Variable | Set by | Purpose |
| --- | --- | --- |
| `SEARXNG_SECRET` | Generated | Signs the image proxy's URLs and the limiter's tokens. |
| `SEARXNG_VALKEY_URL` | Key Value | Where the limiter keeps its counters. |
| `SEARXNG_BASE_URL` | `render-start.sh` | The public URL used in links SearXNG generates. Defaults to the onrender.com URL. Set it yourself if you add a custom domain. |
| `SEARXNG_CONTACT_URL` | You (optional) | Contact URL for your instance, such as `mailto:you@example.com`. The OpenStreetMap engine stays off without it, because OSM's usage policy requires one. |

## Things to know

- **Some engines block cloud IPs.** Engines such as DuckDuckGo and Google sometimes rate-limit or block requests from datacenter IP addresses, which is common for SearXNG on any cloud. SearXNG keeps returning results from the other engines. **Preferences** > **Engines** shows which ones are on, and `/stats` shows each engine's errors.
- **Startup log errors.** With upstream's defaults, SearXNG logs that the `torch` and `openstreetmap` engines failed to load. Both are expected. Set `SEARXNG_CONTACT_URL` to enable OpenStreetMap.
- **"X-Forwarded-For nor X-Real-IP header is set!"** This shows up once in the log after a deploy, when Render's health check reaches SearXNG directly. It's harmless.

## Upgrade

SearXNG publishes [rolling releases](https://hub.docker.com/r/searxng/searxng/tags), not versioned ones. To upgrade, change the image tag at the top of the `Dockerfile` and push. The build fails on purpose if a new release changes the entrypoint line that `render_proxy.py` hooks into.

## License

This template is MIT-licensed. SearXNG is licensed under [AGPL-3.0-or-later](https://github.com/searxng/searxng/blob/master/LICENSE). This template runs the unmodified official image and adds configuration files and a small wrapper around it. If you modify SearXNG's own code and run it as a public service, the AGPL requires you to offer your modified source to its users.
