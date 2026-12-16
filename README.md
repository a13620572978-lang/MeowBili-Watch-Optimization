# 喵哩喵哩 · Watch V2 精选弹幕实验补丁
上游：https://github.com/Darock-Studio/Darock-Bili  
基线提交：6fe026c9ed3cfae3c8f222a8837e05a58205592e  
许可：遵循上游 GNU GPL v3（补丁所修改的上游代码保留原声明；分发构建需提供对应源码及许可）。

## 修改
- 首页推荐：按 BV 号在当前首页生命周期内去重（下拉刷新也保留去重集合），过滤非视频条目，避免并发分页；连续空批最多追加重试两次，失败按钮可重试。
- 保留原推荐参数的主要组合，不再发送可能无限增长的 last_showlist。刷新失败时保留原列表。
- watchOS 普通滚动弹幕：优先按 6 分钟分段请求 Protobuf 弹幕，后台安全解码，按时间片精选；旧 XML 只作为失败回退，不再随机删除至 200 条。
- TimelineView + Canvas 按播放器媒体时间绘制（请求 30fps，上限由系统决定），4.5 秒可见窗口二分检索。暂停时停止连续刷新，拖动进度按媒体时间重定位。过密弹幕会因轨道占用被省略。手表仍仅支持普通滚动模式；不改变 iOS 的弹幕渲染方案。
- 防止切换视频后旧弹幕请求覆盖当前视频。
- 精选：每 1.5 秒时间片最多一条普通滚动弹幕，冲突时先选高赞标记/较高屏蔽权重，再依据文本长度粗略选择；8 秒内相同规范化文本只留一条（每段独立）。每轨原始时间戳间距至少 4.5 秒，保留弹幕出现时间。非官方精选算法，也不保证内容质量或所有稀疏弹幕都保留。
- 当前段及相邻段缓存；距离段末 30 秒预取下一段，跳转按新时间重新加载；失败限 30 秒后重试，同时尝试 XML 回退。仅当服务端确有后半段弹幕且分段接口可用时，才能改善后半段覆盖。

## 本地编译
须使用 macOS、Xcode 及 iOS/watchOS SDK；保持原工程的配套依赖。请在有网络且能取到上游 SwiftPM 依赖的环境中运行。
1. 克隆上游并 checkout 上述基线提交。
2. 将本包解压到源码树外，进入上游仓库：
   `git apply --check /absolute/path/meowbili-watch.patch`
   `git apply /absolute/path/meowbili-watch.patch`
3. 可先运行 `bash /absolute/path/test-selection.sh "$PWD"`（需要 Swift），测试二进制解析、权重、后段、文本去重及轨道容量。
4. 运行 `bash /absolute/path/build-unsigned.sh "$PWD" /absolute/path/MeowBili-Watch-Unsigned.ipa`
脚本会检查 iOS 宿主是否包含 watchOS App 才打包。产物未签名，必须使用自己的开发者团队及匹配 iOS 和 watchOS 目标的签名、标识符和描述文件安装；仅重签 iOS 宿主不足以保证手表安装。

## 可选：GitHub Actions 编译
在你有写权限的个人仓库中，将补丁、test-selection.sh 与 build-unsigned.sh 放在仓库根目录，并把 watch-build.yml 放入 .github/workflows/。提交到默认分支后在 Actions 手动运行。工作流只读取指定上游提交，不会向上游推送。在 GitHub 的 macOS runner 编译成功后下载 artifact；可能因 Xcode/SwiftPM 版本或上游依赖变化需要调整。未实测该工作流，不提供证书也不会自动签名。

## 验证状态
本地已验证补丁可干净应用，且应用后与修改文件一致；Linux 环境没有 Xcode/Swift，未进行 Swift 编译、Swift 测试脚本运行、IPA 构建或真机性能测试。不能据此保证达到 30fps。
建议实测：连续 20 批推荐去重 / 下拉刷新 / 网络失败重试 / 低密度及高密度弹幕 / 暂停恢复 / 跳转进度 / 1.5×播放 / 连续换视频 / 手表独立蜂窝 / 15 分钟功耗。

## 接口参考（社区文档，并非 B 站官方稳定 API）
- https://github.com/Janson20/bilibili-api-collect-mirror/blob/master/grpc_api/bilibili/community/service/dm/v1/dm.proto
- https://lxb007981.github.io/bilibili-API-collect/danmaku/danmaku_proto.html
