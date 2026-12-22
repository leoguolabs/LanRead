# LanRead 章节入口

2026-12-22 部署于 Debian 12 生产机。两个域名共用后端。同日主域名已迁至 lanread.top，见 [迁移记录](../domain-move/README.md)。

## 线上文件与请求路径

- Caddyfile 全局块之后定义 chapters.caddy 的片段。两个公网 HTTPS 站点在兜底 handle 前各写一行 `import lanread_chapters`。保留其他规则和证书设置。每次改动先用 caddy validate 校验完整文件，再用 systemctl reload caddy 热加载。
- Debian nginx 包只监听 127.0.0.1 的 18081 和 18082，默认站点已移出 sites-enabled。lanread.conf 位于 /etc/nginx/conf.d/。缓存目录 /var/cache/lanread-chapters 属于 www-data，权限 0700，容量目标 512 MiB。
- 入口只匹配 GET 和 HEAD 的 /discover/ 且带 read 参数。Caddy 覆盖客户端地址头，Nginx 依据这个地址和 Google 官方网段识别常规爬虫。禁止对公网开放两个回环端口。缓存代理连接失败时，Caddy 可退回原应用端口 8000。
- 18081 按主机和完整 URL 区分缓存。携带 Cookie 或 Authorization 的请求绕开共享缓存。仅保存可缓存的 200 响应。当前页面允许缓存 1 小时，过期时按源站 stale-while-revalidate 策略更新。更新章节时应考虑缓存时效。
- 回源经 18082。普通请求共用每秒 6 次额度，浏览器文档导航单独每秒 4 次，各允许排队突发 10 次。浏览器标记可被伪造，只用于分流。超过窗口返回 429，Retry-After 为 5 秒。Google common-crawlers 官方网段跳过上述限流，原有应用并发上限仍有效。
- google-ranges.py 安装为 /usr/local/sbin/lanread-google-ranges。lanread-google.service 和 .timer 安装在 /etc/systemd/system/。首次启动 Nginx 前要生成 /etc/nginx/lanread-google.geo。每日自动更新，获取或校验失败保留旧列表。可用 systemctl start lanread-google.service 手动刷新。
- 80-lanread-restart.conf 同时用于 /etc/systemd/system/caddy.service.d/ 和 nginx.service.d/。异常退出 3 秒后重启，120 秒内最多启动 10 次。
- 生产机的 /swapfile-lanread 为 2 GiB、权限 0600，fstab 条目为 `/swapfile-lanread none swap sw,nofail 0 0`。内存压力高时不要直接 swapoff。

## 验证与回滚

从外部重复 GET 同一个公开章节，检查响应头 X-LanRead-Cache 及正文、canonical 和 hreflang。无 Cookie 的第二次访问预期 HIT。另查 /health、/robots.txt、/discover/sitemap.xml 和普通书籍页，确认这些路径没有该缓存头。统计 /var/log/nginx/lanread-edge.log 中的域名、分流类别、状态码、缓存状态和耗时。缓存命中的章节不会出现在应用层 SEO 和 A7s 服务端抓取计数中。

部署前的 Caddyfile 和 fstab 位于 /var/backups/lanread-p0-20261222/。主域名迁移后配置已变更，旧回滚脚本不再适用。若需撤销章节代理，先检查与当前配置的差异，再运行同目录的 rollback-edge.sh。该脚本会核对当前配置是否仍为本次版本，然后恢复原文件并热加载。后续如已另改配置，应只移除本次片段和两处引用，避免覆盖其他改动。回滚后再决定是否停用专用 Nginx 和定时器。Swap 和异常重启独立生效。
