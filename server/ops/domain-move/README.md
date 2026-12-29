# LanRead 主域名迁移

2026 年 12 月 22 日起，网站主地址为 https://lanread.top。Google Search Console 已接受地址变更，已提交新站索引和四份子站点地图。Google 的重新抓取和索引转移需要时间。

## 生产路由

- 在两个域名及其 www 版本对应的 HTTP 和 HTTPS 站点中引入 domain.caddy 中的 lanread_move 片段。主域名 HTTPS 的 /discover 另行跳转至带尾斜杠的地址，保留查询参数。常规网页的 301 规则在章节缓存和应用兜底之前执行。
- 继续保有 isla-reader.top 的注册、DNS、证书、邮箱、Google 验证文件及 App 服务。旧版 iOS 和 Android 使用该域名。不要把整个站点重定向，不要改动 Notion 回调。/v1/、/notion/、/discover/api/、/discover/data/、/discover/covers/ 和静态资源仍可直连。App 分享的书籍网页通过 301 到新站。
- 新站的站点地图、canonical、hreflang、结构化数据和网页链接使用 lanread.top。旧站的 sitemap-index.xml、sitemap.xml 和四份 Discover XML 从 /var/lib/lanread-legacy-sitemaps 提供迁移前快照，辅助重新抓取。两个域名的 robots.txt 指向新站。RSS 的历史 GUID 保留，阅读链接指向新站。
- 繁体中文版本的 Nginx 章节缓存使用 `lanread-v4` 前缀。发布模板时同步更新缓存版本，避免缓存的章节缺少语言切换入口。不要整目录覆盖生产书库。迁移时生产导读为 100 本，仓库有独立的编辑版本。

## 核验和恢复

生产机 /var/backups/lanread-domain-20261222 下的 Caddyfile.new 和 nginx.new 是切换时的完整配置。Caddyfile.verify 保留两站验证文件与旧站路由，nginx.before 和 site.before.tgz 为迁移前备份。routes.py post 对照迁移时的应用响应及页面跳转，audit.py 8000 比对当时的站点地图。数据后续变动会导致快照检查有差异，先核对变更来源。

部分 App 调用需要登录和签名，路由验证仅检查 OPTIONS，不要为测试提交真实授权、密钥或统计请求。若需要撤销地址迁移，应协调处理 Search Console 的地址变更、域名跳转、页面元数据和缓存，避免两站相互跳转。
