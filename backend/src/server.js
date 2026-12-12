import "dotenv/config";
import express from "express";
import cors from "cors";
import { HiAnime, HiAnimeError } from "aniwatch";

const app = express();
const PORT = Number(process.env.PORT || 4000);
const REQUEST_TIMEOUT_MS = Number(
  process.env.REQUEST_TIMEOUT_MS || (process.env.VERCEL ? 9000 : 15000)
);
const DEFAULT_USER_AGENT =
  "Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36";

const hianime = new HiAnime.Scraper();

app.use(
  cors({
    origin: process.env.CORS_ORIGIN || "*",
  })
);
app.use(express.json());

function getBaseUrl(req) {
  const proto = req.headers["x-forwarded-proto"] || req.protocol || "http";
  const host = req.headers["x-forwarded-host"] || req.get("host");
  return `${proto}://${host}`;
}

function buildProxyUrl(req, targetUrl, referer) {
  const params = new URLSearchParams({ url: targetUrl });
  if (referer) {
    params.set("referer", referer);
  }
  return `${getBaseUrl(req)}/api/proxy?${params.toString()}`;
}

function rewriteM3u8Playlist(playlistText, playlistUrl, referer, req) {
  const base = new URL(playlistUrl);
  return playlistText
    .split(/\r?\n/)
    .map((line) => {
      const trimmed = line.trim();
      if (!trimmed) return line;

      // Rewrite URI="..." inside tags such as #EXT-X-KEY or #EXT-X-MEDIA
      if (trimmed.startsWith("#")) {
        return line.replace(/URI="([^"]+)"/g, (_, rawUri) => {
          const resolved = new URL(rawUri, base).toString();
          return `URI="${buildProxyUrl(req, resolved, referer)}"`;
        });
      }

      const resolved = new URL(trimmed, base).toString();
      return buildProxyUrl(req, resolved, referer);
    })
    .join("\n");
}

function handleError(res, err) {
  if (err instanceof HiAnimeError) {
    return res.status(err.status || 502).json({
      success: false,
      message: err.message,
      scraper: err.scraper || "aniwatch",
    });
  }
  console.error("[Shoanime Backend Error]", err);
  return res.status(500).json({
    success: false,
    message: err?.message || "Internal server error",
  });
}

app.get("/health", (_req, res) => {
  res.json({
    success: true,
    service: "shoanime-backend",
    status: "ok",
    timestamp: new Date().toISOString(),
  });
});

app.get("/api/home", async (_req, res) => {
  try {
    const data = await hianime.getHomePage();
    res.json({ success: true, data });
  } catch (err) {
    handleError(res, err);
  }
});

app.get("/api/search", async (req, res) => {
  try {
    const q = String(req.query.q || "").trim();
    const page = Math.max(1, Number(req.query.page || 1));
    if (!q) {
      return res.status(400).json({
        success: false,
        message: "Query parameter 'q' is required",
      });
    }
    const data = await hianime.search(q, page);
    res.json({ success: true, data });
  } catch (err) {
    handleError(res, err);
  }
});

app.get("/api/category/:category", async (req, res) => {
  try {
    const { category } = req.params;
    const page = Math.max(1, Number(req.query.page || 1));
    const data = await hianime.getCategoryAnime(category, page);
    res.json({ success: true, data });
  } catch (err) {
    handleError(res, err);
  }
});

app.get("/api/anime/:id", async (req, res) => {
  try {
    const data = await hianime.getInfo(req.params.id);
    res.json({ success: true, data });
  } catch (err) {
    handleError(res, err);
  }
});

app.get("/api/anime/:id/episodes", async (req, res) => {
  try {
    const data = await hianime.getEpisodes(req.params.id);
    res.json({ success: true, data });
  } catch (err) {
    handleError(res, err);
  }
});

app.get("/api/episode/servers", async (req, res) => {
  try {
    const episodeId = String(req.query.episodeId || "").trim();
    if (!episodeId) {
      return res.status(400).json({
        success: false,
        message: "Query parameter 'episodeId' is required",
      });
    }
    const data = await hianime.getEpisodeServers(episodeId);
    res.json({ success: true, data });
  } catch (err) {
    handleError(res, err);
  }
});

app.get("/api/episode/sources", async (req, res) => {
  try {
    const episodeId = String(req.query.episodeId || "").trim();
    const server = String(req.query.server || "hd-1").trim();
    const category = String(req.query.category || "sub").trim();
    const useProxy = req.query.proxy !== "false";

    if (!episodeId) {
      return res.status(400).json({
        success: false,
        message: "Query parameter 'episodeId' is required",
      });
    }

    const data = await hianime.getEpisodeSources(episodeId, server, category);
    const referer = data?.headers?.Referer || "https://megacloud.tv/";

    if (useProxy) {
      const proxiedSources = (data.sources || []).map((src) => ({
        ...src,
        originalUrl: src.url,
        url: src.url ? buildProxyUrl(req, src.url, referer) : src.url,
      }));

      const proxiedTracks = (data.tracks || []).map((track) => ({
        ...track,
        originalFile: track.file,
        file: track.file ? buildProxyUrl(req, track.file, referer) : track.file,
      }));

      return res.json({
        success: true,
        data: {
          ...data,
          sources: proxiedSources,
          tracks: proxiedTracks,
        },
      });
    }

    res.json({ success: true, data });
  } catch (err) {
    handleError(res, err);
  }
});

app.get("/api/proxy", async (req, res) => {
  const targetUrl = String(req.query.url || "").trim();
  const referer = String(req.query.referer || "").trim();

  if (!targetUrl) {
    return res.status(400).json({
      success: false,
      message: "Query parameter 'url' is required",
    });
  }

  let parsed;
  try {
    parsed = new URL(targetUrl);
    if (!["http:", "https:"].includes(parsed.protocol)) {
      return res.status(400).json({ success: false, message: "Invalid URL protocol" });
    }
  } catch {
    return res.status(400).json({ success: false, message: "Malformed target URL" });
  }

  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), REQUEST_TIMEOUT_MS);

  try {
    const upstreamHeaders = {
      "User-Agent": DEFAULT_USER_AGENT,
      Accept: "*/*",
    };
    if (referer) {
      upstreamHeaders.Referer = referer;
      try {
        upstreamHeaders.Origin = new URL(referer).origin;
      } catch {
        // Ignore invalid referer origin
      }
    }
    if (req.headers.range) {
      upstreamHeaders.Range = req.headers.range;
    }

    const upstream = await fetch(parsed.toString(), {
      headers: upstreamHeaders,
      signal: controller.signal,
    });

    const contentType = upstream.headers.get("content-type") || "";
    const isM3u8 =
      parsed.pathname.toLowerCase().endsWith(".m3u8") ||
      contentType.includes("mpegurl");

    res.setHeader("Access-Control-Allow-Origin", "*");

    if (isM3u8 && upstream.ok) {
      const text = await upstream.text();
      const rewritten = rewriteM3u8Playlist(text, parsed.toString(), referer, req);
      res.status(upstream.status);
      res.setHeader("Content-Type", "application/vnd.apple.mpegurl");
      return res.send(rewritten);
    }

    res.status(upstream.status);
    if (contentType) res.setHeader("Content-Type", contentType);
    const contentLength = upstream.headers.get("content-length");
    if (contentLength) res.setHeader("Content-Length", contentLength);
    const acceptRanges = upstream.headers.get("accept-ranges");
    if (acceptRanges) res.setHeader("Accept-Ranges", acceptRanges);
    const contentRange = upstream.headers.get("content-range");
    if (contentRange) res.setHeader("Content-Range", contentRange);

    const buffer = Buffer.from(await upstream.arrayBuffer());
    return res.send(buffer);
  } catch (err) {
    if (err.name === "AbortError") {
      return res.status(504).json({ success: false, message: "Upstream proxy timed out" });
    }
    console.error("[Proxy Error]", err);
    return res.status(502).json({ success: false, message: "Failed to proxy stream" });
  } finally {
    clearTimeout(timeout);
  }
});

if (!process.env.VERCEL) {
  app.listen(PORT, "0.0.0.0", () => {
    console.log(`Shoanime backend running on http://0.0.0.0:${PORT}`);
  });
}

export default app;
