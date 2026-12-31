# Journal 图库的作品来源

首批 25 件作品取自纽约大都会艺术博物馆。读者可按风景、人物、自然、工艺、历史和科学筛选，同一件作品可以属于多个主题。图中所见的简短说明由 LanRead 编写。专栏另有[来源与使用范围](journal-sources.md)。

## 授权与逐件核验

馆方的[开放获取政策](https://www.metmuseum.org/hubs/open-access)将公共领域作品的开放图像和馆藏基本资料按 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) 提供。可在[图库目录](../Isla%20Reader/JournalGallery.json)中按馆藏编号查到每件作品的原页面、署名、年代、预览图、原图和核验日期。

2026 年 12 月 31 日逐件检查了馆藏页面的 Public Domain 标记，以及[馆方 API](https://metmuseum.github.io/) 的 `isPublicDomain` 字段。以葛饰北斋的《神奈川冲浪里》为例，可直接对照[馆藏页](https://www.metmuseum.org/art/collection/search/45434)和[数据记录](https://collectionapi.metmuseum.org/public/collection/v1/objects/45434)。该政策只覆盖明确开放的材料。请单独核实说明文章、商标或其他第三方素材的使用权。

## 更新与撤回

新增作品时，先核对馆方页面与 API 的开放标记、作品编号、署名和图像链接。仅使用 `primaryImageSmall` 对应的原始 JPEG 作为[随应用发布的预览图](../Isla%20Reader/Assets.xcassets/JournalGallery)，将 `primaryImage` 留作高清原图入口。补齐六种界面语言的标题、署名和观察提示，再运行[图库测试](../Isla%20ReaderTests/JournalGalleryTests.swift)和[本地化检查](../scripts/test-localization.sh)。

浏览、搜索和收藏图库作品均可离线完成。只有读者主动打开外部链接时，图库才会访问馆方或许可页面。若需撤回作品，应一并更新目录、预览图和本地化文案并发布新版。已安装的旧版本仍保留其随包预览图。
