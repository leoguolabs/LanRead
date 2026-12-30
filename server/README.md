# LanRead Server

FastAPI 为 LanRead 提供书单、导读、临时 AI 访问、Notion 授权交接、可选统计与更新检查。

## 特性

- iOS 1.1.0 使用 StoreKit 的签名安装凭证。仅旧版接口兼容 HMAC 签名请求。
- 严格的 HTTPS 要求与 HSTS 响应头，默认拒绝明文请求。
- `.env` 配置驱动，方便本地/生产环境切换。
- 模块化的 `app/` 目录，便于后续添加用户与阅读数据相关路由。

---

## 快速开始（本地开发 / 本地自签证书）

1. 准备运行时：

```bash
cd server
python -m venv .venv
source .venv/bin/activate
pip install -e .

```

1. 创建配置：

```bash
cp .env.example .env
# 填写 ISLA_AI_PROVIDER_FILE、ISLA_CLIENT_ID、ISLA_CLIENT_SECRET，并指向 TLS 证书路径。
# 若需前端跨域，设置 ISLA_ALLOWED_ORIGINS 为逗号分隔值或 JSON 数组；留空/[] 则不启用 CORS。

```

1. 生成本地证书（示例，生产请使用受信任证书）：

```bash
# 推荐：使用脚本生成，默认 CN=localhost，证书输出到 server/certs
./scripts/generate-cert.sh
# 指定域名/有效期，并强制覆盖已有文件
./scripts/generate-cert.sh --name example.com --days 365 --force
# 仅有内网/云主机 IP 时，将 CN 设为该 IP（自动写入 SAN），可选额外 --ip 添加更多 IP
./scripts/generate-cert.sh --name 172.16.9.224 --ip 172.16.9.224 --days 365 --force

```

证书生成或拷贝后，容器会以非 root 用户 (默认 uid/gid=1000) 运行，请确保 TLS 文件可读：

```bash
sudochown 1000:1000 certs/server.crt certs/server.key
sudochmod 640 certs/server.crt certs/server.key
# 若需要自定义 UID/GID，可在运行脚本前设置 CERT_UID/CERT_GID 环境变量

```

1. 启动服务（带 TLS，示例用于本地/内网环境）：

```bash
uvicorn app.main:app --host 0.0.0.0 --port 8443 \
  --no-access-log \
  --ssl-keyfile certs/server.key \
  --ssl-certfile certs/server.crt

```

1. 验证服务与当前 AI 提供方。查询不需要密钥，也不会发起推理。

```bash
curl --cacert certs/server.crt https://localhost:8443/health
curl --cacert certs/server.crt https://localhost:8443/v2/ios/ai/provider
```

---

## 动态配置 AI 供应商和模型

把 [配置样例](ai-provider.example.json) 复制到仓库以外的私有目录，填写服务端密钥。生产文件由管理员持有，服务账号只读，权限为 0640。在服务端 `.env` 中设置 `ISLA_AI_PROVIDER_FILE=/etc/lanread/ai-provider.json`，首次启用或修改文件路径后重启 API 服务。此后每次请求读取同一份配置，处理中的请求沿用开始时的配置。

在服务端工作目录中使用该服务的 Python 环境运行以下命令。只换模型时，确认供应商支持当前参数设置。

```bash
python -m app.configure_ai --model gpt-6.1-terra
```

更换供应商时准备完整的候选文件。填写真实服务商名称、API 基础地址、模型、密钥、数据政策链接和对应的保留说明。在隔离环境验证上游调用，再执行替换。

```bash
python -m app.configure_ai --config /secure/path/candidate.json
```

命令检查格式和权限，再原子替换文件。它不发起付费请求。可通过 `GET /v2/ios/ai/provider` 查看生效的名称、主机、模型、授权标识和各语言说明。回滚时用同一命令载入之前的私有配置。不要将密钥放入 Git 或命令参数。

- `protocol` 可选 `openai`、`dashscope`、`compatible`。三种均使用 HTTPS、Bearer 认证和文本 Chat Completions 接口。`endpoint` 省略末尾的 `/chat/completions`。OpenAI 使用 `max_completion_tokens` 和 `store=false`。另两种使用 `max_tokens`，DashScope 还会关闭思考。协议不同的服务需要在服务端增加适配。
- `reasoning_effort` 可省略。模型不接受温度参数时，将 `send_temperature` 设为 `false`。换供应商时移除只适用于原模型的选项。
- `notices` 支持 en、zh-Hans、zh-Hant、ja、ko、hi，缺少翻译时显示必填的英文说明。名称、地址、隐私政策链接或说明变更后，旧票据收到 409，App 重新请求授权。只更换模型或轮换密钥时，已获授权的用户可以继续使用。
- 配置文件不存在、不可读或格式错误时，新版 AI 接口返回 503。只有未设置文件路径的旧部署才使用 `ISLA_API_ENDPOINT`、`ISLA_AI_MODEL` 和 `ISLA_API_KEY` 静态 OpenAI 配置。
- 迁移时先将原 DashScope 的密钥、地址和模型分别移到 `ISLA_LEGACY_API_KEY`、`ISLA_LEGACY_API_ENDPOINT` 和 `ISLA_LEGACY_AI_MODEL`。旧版只使用这组配置，缺少时会停止签发临时令牌。新版不会回退到旧服务。
- AI 和统计票据分别保存在进程内。保持单进程运行，扩容前需要共享票据存储或会话亲和。重启后旧票据失效。

## 端点

- `GET /health` — 健康检查。
- `GET /privacy` 以及 `/zh/privacy`、`/ja/privacy`、`/ko/privacy`、`/hi/privacy` 按当前提供方展示政策，不载入站点分析脚本。
- `GET /v2/ios/ai/provider` 用于授权前展示当前提供方及其数据处理说明。通过 Apple 安装验证后，`POST /v2/ios/ai/ticket` 签发仅用于 LanRead 转发接口的短期票据。
- `POST /v2/ios/ai/chat/completions` 通过 Bearer 票据验证请求，只向已获授权的供应商转发文本，模型由服务端指定。限制请求大小和输出长度。转发时不携带 Apple 凭据或用户请求头。
- 旧版使用 `GET /v1/ai/provider` 查询 DashScope 服务商。
- `POST /v2/ios/ai` 接收 `signed_app_transaction`，使用 Apple 官方服务端库验证签名、环境和 Bundle ID。生产凭证另验 Apple App ID。令牌请求有效期最多 300 秒，返回的可用期扣除 15 秒余量。服务不可用时停止签发。
- `POST /v2/ios/metrics` 使用同样的安装验证，返回有效期 15 分钟、仅可写入统计的随机票据。票据与凭证不建立持久映射。验证阶段不保存交易原文。iOS 默认不启用统计。
- `POST /v1/keys/ai` 兼容旧客户端签名。该接口同样只返回临时令牌及服务地址、模型。
    - 签名计算：`HMAC_SHA256(client_id + "." + nonce + "." + timestamp, client_secret)`，并使用十六进制字符串传输。
- `GET /notion/callback` — Notion OAuth 回调地址。服务端校验 `state` 与 `code`，向 Notion `/v1/oauth/token` 交换 Access Token，生成一次性 `session_id`（缓存 60 秒），再 `302` 跳转到 `lanread://notion/finish?session=...&state=...`（失败则跳到 `lanread://notion/error?msg=...`）。
- `POST /v1/oauth/finalize` — iOS 端携带 `{session_id}` 获取 Notion token JSON。`session_id` 仅可使用一次，读取后立即删除；过期/不存在返回 400。
- `POST /v1/metrics` 接收 `X-Metrics-Key` 临时票据或旧客户端令牌。限定事件类别和来源，不保存请求 ID 或原始错误文本。`ISLA_METRICS_INGEST_TOKEN` 和管理端会话密钥应独立设置。
- `GET /v1/app/update-policy` — 客户端拉取升级策略（软更新/强更新、最低支持版本、App Store 跳转链接、提醒间隔）。
- `GET /admin/metrics/ads` 登录后查看最近 7 天用户自愿上报的广告加载状态。新记录不含广告响应标识或上游错误明文。
- `GET /admin/metrics` — 登录后查看实时统计面板（`ISLA_DASHBOARD_USERNAME`/`ISLA_DASHBOARD_PASSWORD`），数据持久化在 `ISLA_METRICS_DATA_FILE`（默认 `data/metrics.jsonl`，保留数量由 `ISLA_METRICS_MAX_EVENTS` 控制）。
- `POST /admin/metrics/clear` — 登录后清空所有已保留 metrics 事件（内存 + 持久化文件），适合发布前清理测试数据。
- `GET /admin/update-policy` — 登录后可视化编辑升级策略；配置持久化到 `ISLA_UPDATE_POLICY_FILE`（默认 `data/update_policy.json`）。

> 说明：若访问 / 返回 404 属于正常现象（API-only 服务不一定提供根路径页面）。建议用 /health 做可用性检查。
> 

## 日志与监控

- 应用日志默认写入 `app/logs/server.log`（由 `ISLA_LOG_FILE` 控制，使用相对路径时以 `app/` 目录为基准），同时也会输出到 stdout，并按 `ISLA_LOG_MAX_BYTES`/`ISLA_LOG_BACKUP_COUNT` 进行轮转。
- 生产服务避免 DEBUG 日志。API 和书单服务均使用 `--no-access-log` 或 [systemd 覆盖配置](systemd/90-private-requests.conf)。Caddy 另需在全局配置加入[请求过滤规则](ops/domain-move/private-logging.caddy)，并避免额外记录完整请求地址、查询、请求头或重定向响应头。
- 统计写至 `ISLA_METRICS_DATA_FILE`，可用管理面板核对聚合结果。搜索在新版 iOS 设备上完成。用无敏感内容的唯一测试词分别检查旧接口的正常与失败请求，并核对代理、journal、syslog、应用日志、统计文件均无命中。历史日志遵循原轮转周期。

---

## 安全建议

- 生产环境务必使用受信任证书并保持 `ISLA_REQUIRE_HTTPS=true`（配合反向代理的 `X-Forwarded-Proto` 识别）。
- Apple 验证需要 `app/apple_roots/*.cer`。在 TestFlight 验证沙盒路径，正式商店安装使用生产路径。普通 Xcode 安装无法替代这两项检查。生产长期密钥只留在服务端，轮换前检查旧客户端兼容性。
- 票据、OAuth 交接和签发频率限制保存在进程内。单实例部署保持单个工作进程。多实例需要共享短期状态或保证请求落到同一进程，避免票据或授权交接丢失。
- 配置 Notion OAuth 时请仅在服务端 `.env` 设置 `ISLA_NOTION_CLIENT_ID` / `ISLA_NOTION_CLIENT_SECRET`（兼容 `NOTION_CLIENT_ID` / `NOTION_CLIENT_SECRET`），不要下发到客户端。
- 部署时尽量仅暴露必要端口：推荐只暴露 `80/443`，后端应用端口仅本机监听。

---

## 生产部署：TLS 终止在反向代理（推荐，已在 AWS EC2 跑通）

### 目标架构（方案一）

- 公网入口：`https://isla-reader.top`（或 `www.isla-reader.top`）走 **443**，证书由 **Caddy + Let’s Encrypt** 自动签发与续期
- 后端应用：Uvicorn 只在本机提供 HTTP：`127.0.0.1:8000`
- 安全组仅放行：TCP `80/443`（迁移完成后关闭 `8443`）

---

### A. DNS / 安全组准备

1. DNS 解析：
- `@` → A → 指向 EC2 公网 IP（或 Elastic IP）
- `www` → A → 指向同一 IP
1. AWS Security Group（入站）：
- 允许 `TCP 80`（Let’s Encrypt 校验 + HTTP→HTTPS 重定向）
- 允许 `TCP 443`（正式 HTTPS 入口）
- （可选）迁移完成后关闭 `TCP 8443`

> 推荐：绑定 Elastic IP，避免实例公网 IP 变化导致域名失效。
> 

---

### B. 后端：Uvicorn 改为本机 HTTP（127.0.0.1:8000）

1. 进入项目并启用 venv：

```bash
cd /home/ec2-user/Isla-Reader/server
source .venv/bin/activate

```

1. 确认 `.env` 已在 `server/` 目录且变量齐全（例如 `ISLA_AI_PROVIDER_FILE/ISLA_CLIENT_ID/ISLA_CLIENT_SECRET` 等）。

> systemd 模式下建议用 EnvironmentFile 显式加载 .env（见下文）。
> 
1. 手动验证可启动：

```bash
uvicorn app.main:app \
  --host 127.0.0.1 \
  --port 8000 \
  --no-access-log \
  --proxy-headers \
  --forwarded-allow-ips 127.0.0.1

```

1. 验证本机访问：

```bash
curl -I http://127.0.0.1:8000/health

```

---

### C. 用 systemd 托管 Uvicorn（推荐）

创建 `/etc/systemd/system/isla-api.service`（示例为 AWS 上的实际路径）：

```
[Unit]
Description=Isla FastAPI (Uvicorn)
After=network.target

[Service]
Type=simple
User=ec2-user
Group=ec2-user
WorkingDirectory=/home/ec2-user/Isla-Reader/server

# 直接加载项目目录下 .env（需是 KEY=VALUE 格式，不要写 export）
EnvironmentFile=-/home/ec2-user/Isla-Reader/server/.env

Environment=PYTHONUNBUFFERED=1

# 使用 venv 内的 uvicorn，避免 systemd 下找不到命令
ExecStart=/home/ec2-user/Isla-Reader/server/.venv/bin/uvicorn app.main:app \
  --host 127.0.0.1 \
  --port 8000 \
  --no-access-log \
  --proxy-headers \
  --forwarded-allow-ips 127.0.0.1

Restart=always
RestartSec=2
LimitNOFILE=65535

[Install]
WantedBy=multi-user.target

```

加载并启动：

```bash
sudo systemctl daemon-reload
sudo systemctlenable --now isla-api
sudo systemctl status isla-api --no-pager -l

```

查看日志：

```bash
sudo journalctl -u isla-api -e --no-pager

```

确认只监听本机：

```bash
ss -lntp | grep 8000
# 应看到 127.0.0.1:8000

```

---

### Google Cloud 小内存实例的 Discover 过载保护

当前 1 GB 实例运行单个 Uvicorn worker。下表的上限按 worker 计算，每组独立计数，所有来源共享同一组额度。增加 worker 会同时增加缓存副本和请求总量。

| 请求 | 最大并发 | 每秒最多启动 |
| --- | ---: | ---: |
| `/discover/` 书页、章节和列表 | 4 | 12 |
| 导读、书目和分类三个子站点地图合计 | 3 | 6 |
| App 书目接口的非空搜索或 `ready=true` 筛选 | 4 | 12 |

超限时返回 HTTP 503、`Retry-After: 5` 和 `Cache-Control: no-store`。每组每分钟最多写一条 `Discover overload` 警告。首页、健康检查、普通书目分页和导读下载仍可单独访问。发布书目或导读时需同步更新对应 JSON 清单的修改时间，以便服务端刷新站点地图。仅修改元数据分片时，服务端缓存最多保留五分钟，客户端仍遵循响应的缓存期限。

Google Cloud 上的 `lanread-parallel-api.service` 使用 [60-discover-memory.conf](systemd/60-discover-memory.conf) 作为 systemd 覆盖配置，将整个 API 服务限制在 512 MiB。服务触及上限且无法回收内存时可能被终止，由 `Restart=on-failure` 拉起。排查时同时检查重启次数、内存事件和应用日志。

```bash
systemctl show lanread-parallel-api.service -p MemoryMax -p MemoryCurrent -p NRestarts
sudo cat /sys/fs/cgroup/system.slice/lanread-parallel-api.service/memory.events
sudo journalctl -u lanread-parallel-api.service --since '1 hour ago' -g 'Discover overload'
```

### D. 反向代理：Caddy（Amazon Linux 2023 实操版，已跑通）

> 说明：Amazon Linux 2023 上不一定直接有官方仓库包。这里使用 GitHub Release 二进制安装方式。
> 

### 1) 安装依赖（setcap 所在包）

```bash
sudo dnf install -y libcap
command -vsetcap

```

### 2) 下载并安装 Caddy（示例版本 v2.10.0）

```bash
cd /tmp
rm -f caddy.tar.gz caddy

ARCH="$(uname -m)"
if ["$ARCH" ="x86_64" ];then GOARCH="amd64"; \
elif ["$ARCH" ="aarch64" ];then GOARCH="arm64"; \
elseecho"Unsupported arch: $ARCH";exit 1;fi

VER="2.10.0"
curl -fL -o caddy.tar.gz \
"https://github.com/caddyserver/caddy/releases/download/v${VER}/caddy_${VER}_linux_${GOARCH}.tar.gz"

tar -xzf caddy.tar.gz caddy
sudomv caddy /usr/bin/caddy
sudochmod 755 /usr/bin/caddy
sudosetcap cap_net_bind_service=+ep /usr/bin/caddy

caddy version

```

### 3) 创建 caddy 用户与目录

```bash
sudo useradd --system --home /var/lib/caddy --shell /usr/sbin/nologin caddy ||true
sudomkdir -p /etc/caddy /var/lib/caddy /var/log/caddy
sudochown -R caddy:caddy /var/lib/caddy /var/log/caddy
sudochmod 755 /etc/caddy

```

共用 FastAPI 的域名可用 `ISLA_A7S_SITE_DOMAIN=lanread.top` 限定 A7s 前端和爬虫采集范围，包含 www 子域名。未设置时沿用全站采集和 `ISLA_SITE_BASE_URL`。详见 [A7s 配置](docs/a7s-growth-loop.md)。

### 4) 配置 `/etc/caddy/Caddyfile`

```
isla-reader.top www.isla-reader.top {
    reverse_proxy 127.0.0.1:8000

    # 建议默认不启用访问日志，避免 OAuth query 参数写入日志。
    # 如必须启用，请先确保对 query 参数进行脱敏。
}

```

格式化（可选）：

```bash
sudo caddyfmt --overwrite /etc/caddy/Caddyfile

```

### 5) 配置 systemd：`/etc/systemd/system/caddy.service`

> 关键点：必须授予绑定 80/443 的能力。另外，若设置了 NoNewPrivileges=true，建议使用 AmbientCapabilities 显式授权。
> 

```
[Unit]
Description=Caddy web server
After=network-online.target
Wants=network-online.target

[Service]
Type=notify
User=caddy
Group=caddy

# 允许绑定 80/443
AmbientCapabilities=CAP_NET_BIND_SERVICE
CapabilityBoundingSet=CAP_NET_BIND_SERVICE

ExecStart=/usr/bin/caddy run --environ --config /etc/caddy/Caddyfile
ExecReload=/usr/bin/caddy reload --config /etc/caddy/Caddyfile

WorkingDirectory=/var/lib/caddy
StateDirectory=caddy
RuntimeDirectory=caddy

LimitNOFILE=1048576
LimitNPROC=512
PrivateTmp=true
ProtectSystem=full
ProtectHome=true
NoNewPrivileges=true

[Install]
WantedBy=multi-user.target

```

启动并设置开机自启：

```bash
sudo systemctl daemon-reload
sudo systemctlenable --now caddy
sudo systemctl status caddy --no-pager -l

```

查看日志（证书签发失败/解析不对时这里最关键）：

```bash
sudo journalctl -u caddy -e --no-pager

```

---

### E. 验证（生产）

1. 验证证书与 HTTPS：

```bash
curl -Iv https://isla-reader.top
curl -Iv https://www.isla-reader.top

```

期望看到：

- `issuer: Let's Encrypt`
- `SSL certificate verify ok.`
- 响应头包含 `via: 1.1 Caddy`
- `server: uvicorn`（代表反向代理成功转到后端）
1. 验证健康检查：

```bash
curl -I https://isla-reader.top/health

```

1. 验证业务接口（示例）：

```bash
curl -X POST https://isla-reader.top/v1/keys/ai \
  -H"Content-Type: application/json" \
  -d'{"client_id":"your-client-id","nonce":"123","timestamp":1700000000,"signature":"hmac_hex"}'

```

---

### F. 迁移收口（建议）

- iOS 客户端改为走 `https://isla-reader.top`（443）后：
    - AWS 安全组关闭 `8443`
    - 后端服务仅本机监听 `127.0.0.1:8000`（不暴露公网）

---

## Docker 部署脚本

- 位置：`server/scripts/`
- `deploy.sh`：在干净主机上构建镜像并运行容器。默认读取 `server/.env`，挂载 `server/certs` 为 `/certs`，映射端口 `8443`。
- `restart.sh`：拉取最新基础镜像、重建并重启容器（应用最新代码）。
- `stop.sh [--remove|-r]`：停止容器，`-remove` 同时删除容器。

示例：

```bash
cd server
./scripts/deploy.sh# 首次部署
# 更新代码后
./scripts/restart.sh
# 停止并删除容器
./scripts/stop.sh --remove

```

> 注意：若采用“反向代理终止 TLS”的生产方案，容器内的 8443 TLS 模式通常不再需要，对外只暴露 80/443 即可。
> 

---

## 维护脚本

- `clear-metrics.sh`：直接清空统计数据文件（默认读取 `.env` 的 `ISLA_METRICS_DATA_FILE`，相对路径按 `app/` 目录解析）。若服务正在运行，执行后请重启以清除内存缓存。
- Dashboard/API 清空：`POST /admin/metrics/clear` 会同时清理内存与文件，不需要重启服务，推荐用于发布前清理。

示例：

```bash
cd server
./scripts/clear-metrics.sh
```

---

## 后续扩展

- 在 `app/routers/` 添加用户注册/登录、阅读数据同步等路由。
- 若需要数据库支持，可在 `app/config.py` 中扩展连接配置并添加 ORM。

---

### 你现在可以直接做的一步小优化（可选但推荐）

你目前根路径 `/` 返回 404 是正常的，但为了更直观地验证“反代是否正常”，你可以在 Caddy 里把根路径重定向到 `/health`（可选）：

```
isla-reader.top www.isla-reader.top {
    @root path /
    redir @root /health 302

    reverse_proxy 127.0.0.1:8000
}

```

---

如果你愿意，我也可以按你仓库实际结构帮你输出一个 **git diff patch**（只改 README + 增加两个 systemd unit 示例文件），你直接 `git apply` 就能落地。你只要告诉我：你希望这些 systemd 示例放在仓库哪里（比如 `server/deploy/systemd/` 还是 `server/scripts/`）。
