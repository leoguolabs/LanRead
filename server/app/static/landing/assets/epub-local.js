/* Pure browser-local ZIP + EPUB 2/3 parser. Zero external dependencies, zero file uploads. */
const LanReadEpub = (() => {
  const decoder = new TextDecoder("utf-8");

  class EpubError extends Error {
    constructor(code, details = {}) {
      super(code);
      this.code = code;
      this.details = details;
    }
  }

  function findEocd(bytes) {
    const minPos = Math.max(0, bytes.length - 65557);
    for (let i = bytes.length - 22; i >= minPos; i--) {
      if (
        bytes[i] === 0x50 &&
        bytes[i + 1] === 0x4b &&
        bytes[i + 2] === 0x05 &&
        bytes[i + 3] === 0x06
      ) {
        return i;
      }
    }
    throw new EpubError("invalidArchive");
  }

  async function inflateRaw(data) {
    if (typeof DecompressionStream === "undefined") {
      throw new EpubError("unsupportedBrowser");
    }
    const stream = new Blob([data]).stream().pipeThrough(new DecompressionStream("deflate-raw"));
    const buf = await new Response(stream).arrayBuffer();
    return new Uint8Array(buf);
  }

  async function unzip(arrayBuffer) {
    const bytes = new Uint8Array(arrayBuffer);
    const view = new DataView(arrayBuffer);
    const eocdOffset = findEocd(bytes);
    const totalEntries = view.getUint16(eocdOffset + 10, true);
    const cdOffset = view.getUint32(eocdOffset + 16, true);

    const entries = new Map();
    let offset = cdOffset;
    for (let i = 0; i < totalEntries; i++) {
      if (view.getUint32(offset, true) !== 0x02014b50) break;
      const compression = view.getUint16(offset + 10, true);
      const compSize = view.getUint32(offset + 20, true);
      const nameLen = view.getUint16(offset + 28, true);
      const extraLen = view.getUint16(offset + 30, true);
      const commentLen = view.getUint16(offset + 32, true);
      const localHeaderOffset = view.getUint32(offset + 42, true);
      const name = decoder.decode(bytes.subarray(offset + 46, offset + 46 + nameLen));
      entries.set(name, { name, compression, compSize, localHeaderOffset });
      offset += 46 + nameLen + extraLen + commentLen;
    }

    async function readEntryBytes(path) {
      const normalized = path.replace(/^\/+/, "");
      const entry = entries.get(normalized) || entries.get(decodeURIComponent(normalized));
      if (!entry) return null;
      const lh = entry.localHeaderOffset;
      const nameLen = view.getUint16(lh + 26, true);
      const extraLen = view.getUint16(lh + 28, true);
      const dataStart = lh + 30 + nameLen + extraLen;
      const raw = bytes.subarray(dataStart, dataStart + entry.compSize);
      if (entry.compression === 0) return raw;
      if (entry.compression === 8) return await inflateRaw(raw);
      throw new EpubError("unsupportedCompression", { method: entry.compression });
    }

    async function readEntryText(path) {
      const raw = await readEntryBytes(path);
      return raw ? decoder.decode(raw) : "";
    }

    return { entries, readEntryBytes, readEntryText };
  }

  function resolvePath(baseFile, relPath) {
    if (!relPath) return "";
    const cleanRel = relPath.split("#")[0];
    const parts = baseFile.split("/");
    parts.pop();
    for (const seg of cleanRel.split("/")) {
      if (!seg || seg === ".") continue;
      if (seg === "..") parts.pop();
      else parts.push(seg);
    }
    return parts.join("/");
  }

  function countTextMetrics(text) {
    const cjkMatches = text.match(/[\u3040-\u30ff\u3400-\u4dbf\u4e00-\u9fff\uac00-\ud7af]/g) || [];
    const nonCjk = text.replace(/[\u3040-\u30ff\u3400-\u4dbf\u4e00-\u9fff\uac00-\ud7af]/g, " ");
    const words = (nonCjk.match(/[\p{L}\p{N}][\p{L}\p{M}\p{N}\u200c\u200d]*(?:['’-][\p{L}\p{N}][\p{L}\p{M}\p{N}\u200c\u200d]*)*/gu) || []).length;
    const cjkChars = cjkMatches.length;
    return { words, cjkChars, totalUnits: words + cjkChars };
  }

  function htmlToMarkdown(htmlString) {
    const parser = new DOMParser();
    const doc = parser.parseFromString(htmlString, "text/html");
    doc.querySelectorAll("script, style, nav").forEach((n) => n.remove());

    const blocks = [];
    const walk = (node) => {
      if (!node) return;
      if (node.nodeType === Node.ELEMENT_NODE) {
        const tag = node.tagName.toLowerCase();
        if (/^h[1-6]$/.test(tag)) {
          const level = Number(tag[1]);
          const txt = node.textContent.replace(/\s+/g, " ").trim();
          if (txt) blocks.push(`${"#".repeat(Math.min(level + 1, 6))} ${txt}`);
          return;
        }
        if (tag === "p" || tag === "blockquote" || tag === "li") {
          const txt = node.textContent.replace(/\s+/g, " ").trim();
          if (txt) {
            if (tag === "blockquote") blocks.push(`> ${txt}`);
            else if (tag === "li") blocks.push(`- ${txt}`);
            else blocks.push(txt);
          }
          return;
        }
        for (const child of node.childNodes) walk(child);
      }
    };
    walk(doc.body);
    if (!blocks.length && doc.body) {
      const fallback = doc.body.textContent.replace(/\s+/g, " ").trim();
      if (fallback) blocks.push(fallback);
    }
    return {
      markdown: blocks.join("\n\n"),
      plainText: blocks.join("\n"),
      heading: (doc.querySelector("h1, h2, h3, title")?.textContent || "").replace(/\s+/g, " ").trim(),
    };
  }

  async function parseFile(file, { unknownAuthor = "Unknown", chapterLabel = "Chapter" } = {}) {
    const buffer = await file.arrayBuffer();
    const zip = await unzip(buffer);
    const parser = new DOMParser();

    const containerXml = await zip.readEntryText("META-INF/container.xml");
    if (!containerXml) throw new EpubError("missingContainer");
    const containerDoc = parser.parseFromString(containerXml, "application/xml");
    const opfPath = containerDoc.querySelector("rootfile")?.getAttribute("full-path");
    if (!opfPath) throw new EpubError("missingPackage");

    const opfXml = await zip.readEntryText(opfPath);
    const opfDoc = parser.parseFromString(opfXml, "application/xml");

    const metaText = (selector) => {
      const el = opfDoc.querySelector(selector);
      return el ? el.textContent.replace(/\s+/g, " ").trim() : "";
    };

    const metadata = {
      title: metaText("metadata title, title") || file.name.replace(/\.epub$/i, ""),
      author: metaText("metadata creator, creator") || unknownAuthor,
      publisher: metaText("metadata publisher, publisher") || "—",
      language: metaText("metadata language, language") || "—",
      identifier: metaText("metadata identifier, identifier") || "—",
      date: metaText("metadata date, date") || "—",
      description: metaText("metadata description, description") || "",
      fileSizeBytes: file.size,
      fileName: file.name,
    };

    const manifest = new Map();
    let coverHref = "";
    let coverMime = "image/jpeg";
    let navHref = "";
    let ncxHref = "";

    const coverMetaId = opfDoc.querySelector('meta[name="cover"]')?.getAttribute("content") || "";
    opfDoc.querySelectorAll("manifest item").forEach((item) => {
      const id = item.getAttribute("id") || "";
      const href = item.getAttribute("href") || "";
      const mediaType = item.getAttribute("media-type") || "";
      const props = item.getAttribute("properties") || "";
      manifest.set(id, { id, href, mediaType, props });
      if (props.includes("cover-image") || (coverMetaId && id === coverMetaId)) {
        coverHref = href;
        coverMime = mediaType || coverMime;
      }
      if (props.includes("nav")) navHref = href;
      if (mediaType === "application/x-dtbncx+xml") ncxHref = href;
    });

    if (!coverHref) {
      for (const item of manifest.values()) {
        if (item.mediaType.startsWith("image/") && /cover/i.test(item.id + item.href)) {
          coverHref = item.href;
          coverMime = item.mediaType;
          break;
        }
      }
    }

    let coverDataUrl = "";
    if (coverHref) {
      const coverBytes = await zip.readEntryBytes(resolvePath(opfPath, coverHref));
      if (coverBytes) {
        const blob = new Blob([coverBytes], { type: coverMime });
        coverDataUrl = URL.createObjectURL(blob);
      }
    }

    const toc = [];
    if (navHref) {
      const navHtml = await zip.readEntryText(resolvePath(opfPath, navHref));
      const navDoc = parser.parseFromString(navHtml, "text/html");
      navDoc.querySelectorAll("nav a").forEach((a) => {
        const label = a.textContent.replace(/\s+/g, " ").trim();
        if (label) toc.push({ label, href: a.getAttribute("href") || "" });
      });
    } else if (ncxHref) {
      const ncxXml = await zip.readEntryText(resolvePath(opfPath, ncxHref));
      const ncxDoc = parser.parseFromString(ncxXml, "application/xml");
      ncxDoc.querySelectorAll("navPoint").forEach((pt) => {
        const label = pt.querySelector("navLabel text")?.textContent?.replace(/\s+/g, " ").trim();
        const src = pt.querySelector("content")?.getAttribute("src") || "";
        if (label) toc.push({ label, href: src });
      });
    }

    const chapters = [];
    const spineItems = [...opfDoc.querySelectorAll("spine itemref")];
    let idx = 0;
    for (const ref of spineItems) {
      const idref = ref.getAttribute("idref");
      const item = manifest.get(idref);
      if (!item || !/html|xml/i.test(item.mediaType)) continue;
      const fullPath = resolvePath(opfPath, item.href);
      const html = await zip.readEntryText(fullPath);
      if (!html) continue;
      const extracted = htmlToMarkdown(html);
      const metrics = countTextMetrics(extracted.plainText);
      if (metrics.totalUnits === 0) continue;
      idx += 1;
      chapters.push({
        index: idx,
        title: extracted.heading || `${chapterLabel} ${idx}`,
        href: item.href,
        words: metrics.words,
        cjkChars: metrics.cjkChars,
        totalUnits: metrics.totalUnits,
        markdown: extracted.markdown,
      });
    }

    return { metadata, coverDataUrl, coverMime, toc, chapters };
  }

  function trackComplete(toolSlug) {
    try {
      if (typeof window.a7s === "function") {
        window.a7s("tool_complete", {
          tool: String(toolSlug || "").slice(0, 64),
          lang: (document.documentElement.lang || "en").slice(0, 16),
          section: "tools",
        });
      }
      const payload = JSON.stringify({
        event_type: "tool_complete",
        path: location.pathname,
        lang: document.documentElement.lang || "en",
        cta_target: "tool",
        cta_label: toolSlug,
        referrer: document.referrer || "",
      });
      if (navigator.sendBeacon) {
        navigator.sendBeacon("/v1/seo/event", new Blob([payload], { type: "application/json" }));
      }
    } catch {}
  }

  return { parseFile, trackComplete };
})();
