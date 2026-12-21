# LanRead × A7s Analytics & Agent Growth Loop

本指南说明如何在 **LanRead 官网 (`lanread.top`) 与澜阅书单 (`/discover/`)** 启用 A7s Analytics，并接入 MCP 跑通“看数据 → 找机会 → 改代码 → 上线复盘”的 Agent 增长闭环。

## 1. 已集成的代码能力

- **全站前端埋点注入**：配置 `ISLA_A7S_SITE_KEY` 后，`server/app/seo_meta.py` 的 `build_analytics_head_tags()` 会在所有官网页面（首页、`/features/*`、`/compare/*`、`/tools/*`、文档页）及 `/discover/` 的 `<head>` 中注入唯一一份 `window.a7s` 队列占位与 `a7s-privacy.js` 延迟脚本（默认 `data-url-privacy="standard"`、`data-outbound-links`、`data-scroll-depth`、`referrerpolicy="no-referrer"`，自动过滤非 UTM 查询参数，不泄露 `/discover/?q=` 搜索词）。
- **统一自定义事件**（与现有 `/v1/seo/event` 并行发送，不含 PII）：
  - `appstore_click`：点击 App Store 下载按钮（附 `label`、`lang`、`section`，`/discover/` 额外附 `work` 与 `channel`）
  - `tool_complete`：完成 `/tools/*` 浏览器端 EPUB 工具处理（附 `tool`、`lang`、`section="tools"`）
  - `guide_start`：在 `/discover/` 打开书单导读（附 `work`、`lang`、`section="discover"`、`channel`）
  - `app_open_attempt`：在 `/discover/` 点击 `lanread://recommendation/...` 唤起 App（附 `work`、`lang`、`section="discover"`、`channel`）
  - `cta_click`：其他 `[data-cta]` 按钮点击
- **服务端 AI 爬虫异步批量上报**（`server/app/a7s_collector.py`）：
  - 配置 `ISLA_A7S_SECRET_KEY`（或 `A7S_SECRET_KEY`）后自动启用，作为 ASGI 中间件挂在 `DiscoverRequestLimit` 外层（因此也能观测到过载保护返回的 `503`）。
  - 仅采集 `GET`/`HEAD` 的公开页面与 `/robots.txt`、`/sitemap*.xml`、`/llms.txt`、`/discover/feed*.xml`，自动跳过静态资源、`/v1/`、`/admin/`、`/discover/api/` 和扫描探测路径。
  - 识别主流 AI 爬虫/Agent UA 及 `Signature-Agent` 请求头，使用有界内存队列（上限 2,000 条）每 5 秒或满 100 条异步批量发送至 `https://a7s.ai/api/collect`，适配 512 MiB 单 worker 实例。
- **GEO 基础增强**：
  - 新增 `GET/HEAD /llms.txt`，向 AI 爬虫与助手提供 LanRead 官网、`/tools/` 和 `/discover/` 的结构化索引。
  - 第一方 `server/app/seo_analytics.py` 同步新增 `ai_search` 引荐渠道（ChatGPT / Perplexity / Claude / Gemini / Kimi 等）及扩展 AI 爬虫识别。

---

## 2. 生产环境变量与反向代理配置

### 2.1 在 A7s 创建站点
1. 登录 [a7s.ai](https://a7s.ai) 创建站点 `lanread.top`（或通过已授权的 A7s MCP 执行 `create_site`）。
2. 复制：
   - 公开站点标识：`s_...`（前端可见）
   - 服务端密钥：`a7s_sk_...`（**仅存于服务器 `.env`，切勿写入前端或仓库**）

### 2.2 更新生产服务器 `.env`

```bash
ISLA_A7S_SITE_DOMAIN=lanread.top
ISLA_A7S_SITE_KEY=s_xxxxxxxxxxxxxxxx
ISLA_A7S_SCRIPT_URL=https://a7s.ai/js/a7s-privacy.js
ISLA_A7S_URL_PRIVACY=standard
ISLA_A7S_COOKIELESS=false
ISLA_A7S_OUTBOUND_LINKS=true
ISLA_A7S_SCROLL_DEPTH=true

# 服务端 AI 爬虫采集（不暴露给浏览器）
ISLA_A7S_SECRET_KEY=a7s_sk_xxxxxxxxxxxxxxxx
ISLA_A7S_COLLECT_URL=https://a7s.ai/api/collect
ISLA_A7S_TRUSTED_IP_HEADER=X-Trusted-Client-IP
```

生产环境由多个域名共用 FastAPI。`ISLA_A7S_SITE_DOMAIN=lanread.top` 将前端脚本与服务端上报限定在 `lanread.top` 和 `www.lanread.top`，并按请求域名生成事件 URL。保留原有 `ISLA_SITE_BASE_URL`，避免改变 SEO 规范链接。其他域名的反向代理应删除传入的 `X-Trusted-Client-IP`。

### 2.3 Caddy 透传不可伪造的单值客户端 IP

A7s 服务端采集要求单值、不可伪造的客户端 IP（绝不信任 `X-Forwarded-For` 首项）。在 `/etc/caddy/Caddyfile` 的 `reverse_proxy` 块中无条件覆写该请求头：

```caddy
lanread.top www.lanread.top {
    reverse_proxy 127.0.0.1:8000 {
        header_up X-Trusted-Client-IP {remote_host}
    }
}
```

> 若站点前面套了 Cloudflare 橙云代理，改为设置 `ISLA_A7S_TRUSTED_IP_HEADER=CF-Connecting-IP`（并确保源站仅接受 Cloudflare 回源）。

---

## 3. 接入 A7s MCP，跑通 Agent 增长闭环

### 3.1 连接 MCP 客户端

- **Claude Code**：
  ```sh
  claude mcp add --transport http a7s https://a7s.ai/mcp
  ```
- **Antigravity / Cursor / Codex / T3 Code**：配置 Streamable HTTP MCP 端点 `https://a7s.ai/mcp` 并完成 OAuth 授权。

Codex 只读分析可用 `codex mcp login a7s --scopes stats:read,offline_access`。创建站点、漏斗、标注等写操作需要另行授权。

### 3.2 建议创建的 3 条核心漏斗（可通过 `create_funnel` 创建）

1. **官网内容 → App Store 转化**：`pageview`（`/`、`/features/*`、`/compare/*`） → `appstore_click`
2. **免费工具 → App Store 转化**：`pageview`（`/tools/*`） → `tool_complete` → `appstore_click`
3. **澜阅书单 → 导读 → 唤起/下载**：`pageview`（`/discover/`） → `guide_start` → `app_open_attempt` / `appstore_click`

### 3.3 每周 Agent 增长巡检提示词模板

```text
请使用 A7s MCP 检查 lanread.top 最近 14 天的数据（按同星期 dow 对比）：
1. 调用 list_sites、get_top_stats、get_session_stats、get_ai_readers 汇报真人、AI 爬虫与 AI 引荐真人变化；
2. 对比 appstore_click、tool_complete、guide_start、app_open_attempt 四个事件在各语言与各落地页的转化率；
3. 调用 get_seo_opportunities 与 run_aeo_audit，列出排在 Google 4-20 名的潜力页、AI 爬虫抓得多但转化低的 /discover/ 页面，以及 4xx/503 异常路径；
4. 给出 1-3 个最小高影响改版建议（先等我确认后再建分支改代码，上线后用 create_annotation 打时间线标注）。
```

---

## 4. 部署后验收清单

1. `curl -s https://lanread.top/ | grep -c 'a7s-privacy.js'` 返回 `1`
2. `curl -s 'https://lanread.top/discover/?ui=en' | grep -c 'a7s-privacy.js'` 返回 `1`
3. `curl -sI https://lanread.top/llms.txt` 返回 `HTTP/2 200`
4. 浏览器打开 `https://lanread.top/` 与 `/discover/`，在 A7s 实时面板看到访问，点击工具/导读/App Store 按钮确认事件到达
5. 用 `curl -A "GPTBot/1.2" https://lanread.top/llms.txt` 验证服务端上报，在 A7s `get_ai_readers` 中确认出现记录（注意：生产环境不要伪造流量，仅做一次连通性验证）
6. 登录 `https://lanread.top/v1/seo/summary`，确认 `configuration.a7s_configured` 与 `configuration.a7s_server_side_configured` 均为 `true`
