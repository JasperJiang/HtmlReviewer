# HTML Reviewer 回归测试指引

本文件是唯一入口。先查[规则覆盖表](#规则覆盖表)与[用例索引](#用例索引)，再按[执行流程](#执行流程)逐项取证。只有收到回归执行任务后才运行文中的命令。维护文档时只做静态检查，禁止生成样本、启动测试、访问测试站或操作业务数据。

## 目录与命名

```text
docs/regression/
├── regression_guidence.md
└── cases/
    ├── entry/case_001_first_launch.md
    ├── attachments/case_009_extensions.md
    ├── session/case_015_close_cleanup.md
    ├── rendering/case_019_offline_content.md
    ├── reader/case_023_scroll_bars.md
    ├── sharing/case_031_cancel_share.md
    ├── network/case_034_online_chart.md
    ├── layout/case_039_phone_layout.md
    └── recovery/case_046_web_content_exit.md
```

上图每组展示一份用例。项目没有后端接口目录，按用户触发的 iOS 入口和业务职责分组。跨组场景只在主入口建档，调用链中标注相关组件。R047 由分享提供方触发，归入 sharing，模块仍为异常恢复。

| 接口组 | 主要入口与覆盖场景 | 代码入口 | 用例数 |
| --- | --- | --- | --- |
| [entry](#entry) | 桌面、文件 URL 与来源应用分享 | [App/ReviewerApp.swift](../../App/ReviewerApp.swift) | 9 |
| [attachments](#attachments) | 附件格式、文件可达性与资源隔离 | [Shared/Attachment.swift](../../Shared/Attachment.swift) | 7 |
| [session](#session) | 临时副本、网页状态及前后台切换 | [Shared/Attachment.swift](../../Shared/Attachment.swift) | 5 |
| [rendering](#rendering) | 本地 HTML、脚本及触控 | [Shared/Browser.swift](../../Shared/Browser.swift) | 4 |
| [reader](#reader) | 滚动、导航、刷新与查找 | [Shared/PreviewRoot.swift](../../Shared/PreviewRoot.swift) | 9 |
| [sharing](#sharing) | 系统面板、导出及扩展回读 | [Shared/PreviewRoot.swift](../../Shared/PreviewRoot.swift) | 5 |
| [network](#network) | 在线子资源与独立网页窗口 | [Shared/Browser.swift](../../Shared/Browser.swift) | 6 |
| [layout](#layout) | 设备尺寸、方向、系统外观和折叠 | [Shared/PreviewRoot.swift](../../Shared/PreviewRoot.swift) | 7 |
| [recovery](#recovery) | WebKit 进程终止与恢复 | [Shared/Browser.swift](../../Shared/Browser.swift) | 1 |

- 正文位于 `cases/<group>/case_<三位编号>_<scenario>.md`，目录名与接口组一致。用小写英文和下划线。全局编号与稳定 ID 一一对应，如 `001` 对应 R001。新增从未用过的编号继续，改名、移动、排序不改 ID。
- 通过本页索引或 `cases/*/case_*.md` 查找用例。`cases/` 根目录只放业务分组，每个用例仅在所属分组保存一份。
- R015 负责本地关闭清理，微信重分享单列 R048。R028 负责本地刷新，延迟时重复点击单列 R049。这些场景可以独立执行。

维护时先匹配规则、目标、类型和适用端，只有独立缺口才占用新编号。退役记录保留编号并移出活跃索引和覆盖表。R012、R013 验证系统筛选，R051、R050 验证实际接收后的拒绝。R038 与 R052 分别覆盖重试、直接返回。R007 与 R053 区分用户取消和被新任务取代。

## 目标与范围

验证用户能从真实来源打开正确的单个 HTML 文件，在设备尺寸变化和临时中断后继续阅读，关闭时原件不变且本次预览副本得到清理。覆盖主应用 HTMLReviewer、分享扩展 PreviewShare、共同使用的本地文件和网页预览流程，以及直接影响预览的外部依赖。

- 依据为[首版需求](../需求文档.md)、[工程配置](../../project.yml)、[运行说明](../../README.md)和下方代码路径。[历史验证记录](../模拟器测试.md)只用于定位风险和比对，不能充当当前构建的证据。
- 不要求支持 ZIP 解压、多文件项目、文件管理或任意后台服务。拒绝不支持的输入、缺失配套资源的降级仍属范围。第三方服务只检查入口、依赖响应和返回预览的行为，不回归第三方自身的功能。
- 不向外部人员发送消息或文件，不使用生产数据，不更改系统安全策略。真机、模拟器、测试站分别标识，不能互相代替。测试中只使用可丢弃的已授权样本，HTML 可以运行脚本并联网。

## 执行流程

1. **选择用例。** 固定构建、范围和所选变体。快速冒烟沿用 R001、R006、R020、R025、R027、R029、R033、R015。涉及布局或窗口切换时追加 R039、R040、R043、R044。完整回归覆盖索引全部 53 项，默认本地范围见索引。P0 优先关注主流程和数据完整性，P1 关注异常和边界，P2 留给低风险补充场景。优先级不改变判定标准。
2. **检查前置条件。** 对照索引的依赖、待确认项和用例正文，逐项核验设备、入口、账号、服务、调试权限和证据读取能力。若部分变体受阻，先完成其余可独立验证的部分。
3. **准备数据与记录基线。** 为每次执行分配唯一 Run ID，例如 UTC 时间加随机 UUID。按 Run ID、用例 ID、变体、尝试次数分开保存证据。记录文件名、字节数、SHA-256、来源位置代号、初始页面值、容器基线、网络与设备姿态。
4. **触发。** 按第 5 节建立前态，预览用例从新会话开始，除非步骤要求连续操作。采用用例指定的来源，记录入口、触发时间、执行进程和实际分支。在执行记录里为每步写下工具、输入、预期、输出及下一步引用。负例区分系统过滤与实际送达，按各自目标取证。
5. **获取证据。** 按[异步等待与取证](#异步等待与取证)观察状态变化。关联同一个附件、窗口和进程，记录变化项和不应变化的项。遮挡后台视图后，验证前台元素确实可操作。
6. **逐项验收。** 对照检查项、验收项和各变体，填写[结果记录](#结果记录)。缺少数据时保留空缺原因，不从旧截图推断结论。
7. **清理与恢复。** 先核对产品自身清理，再移除本轮资料。正常、失败和中断路径都必须记录恢复结果。
8. **报告。** 汇总四种状态、未执行清单、失败复现步骤、缺失证据和风险。修复后另开 run_id，仅复跑受影响的失败项、相邻项与相关冒烟项，原始记录保留。

## 环境与权限

| 对象 | 如何识别和核验 | 权限与限制 |
| --- | --- | --- |
| 构建 | 在 Xcode 检查 HTMLReviewer scheme、Debug 或 Release、构建号、源码快照、Xcode 版本与设备系统。工程最低 iOS 17 | 真机核对应用和扩展的签名团队。仅记录团队代号，不收集私钥、证书、密码、令牌或验证码 |
| 进程 | 主应用 `com.jasper.HTMLReviewer`，扩展 `com.jasper.HTMLReviewer.PreviewShare`。对照 Xcode 调试目标和当前前台界面 | 应用无自建登录。仅读取授权测试进程和对应沙盒。未取得调试或容器权限的内部检查不能据 UI 推定 |
| 启动配置 | Xcode → Scheme → Run → Arguments 检查 `REVIEW_SAMPLE`。真实交接、首页及重启用例必须移除它 | 仅 Debug 模拟器可用 `Sample.html` 调试直开。自动化用例自行设置，不能凭此认定外部交接成功 |
| 来源与网络 | 记录微信或邮件版本、测试账号代号、附件是否已下载、系统分享入口、网络开关、受控站点环境和批次 | 使用预配置的测试账号与已有附件。不得将明文凭证写入 Markdown、命令、环境示例、日志或截图。未授权站点禁止请求、部署或故障注入 |

## 设备与入口

- 常规覆盖选 iPhone 18 Pro、窄屏 iPhone、iPad Pro 11 英寸和 iPhone Duo，记录实际型号。至少在一台手机跑完整通用集，在 iPad 和 Duo 复跑冒烟与对应设备用例。涉及兼容性时加测项目最低 iOS 17 与当前开发系统。仅真实来源扩展回归使用已配置的微信、邮件真机。
- 主应用入口为文件提供方将文件 URL 交给应用，经过 `Landing.open → Attachment.read → PreviewRoot`。扩展入口为分享面板选择 HTML Reviewer，经过 `ShareController → loadFileRepresentation → Attachment.read → PreviewRoot`。两者共用 Reader 和 WKWebView。通过 Xcode 调试进程区分入口。分享扩展的关闭落点是来源应用，主应用的关闭落点是首页。
- 未指定入口的浏览用例用主应用打开本地样本，再抽查分享扩展。可把生成的样本放到测试设备的「文件」中。系统或来源应用未提供目标入口时，先用同一文件从「文件」对照。有效文件缺入口要记录兼容问题，不能用调试直开代替真实交接。负例被系统过滤时，只可判入口过滤通过，未触发的应用分支须单独注明。
- Duo 在 Device Hub 选中专用模拟器，使用 Closed、Partially Open、Open 和 Rotate Right。用 `xcrun simctl io "$UDID" enumerate` 核对显示器，再用 `xcrun simctl io "$UDID" screenshot --display="$SCREEN" "$OUT.png"` 取图。UDID、SCREEN、OUT 分别为设备标识、屏幕 ID 和输出路径前缀。确认截图为活动屏且有当前报告。上轮外屏 1398 × 2034 px、展开横向 2853 × 2007 px、纵向 2007 × 2853 px，仅作参考，勿把像素当作应用窗口点数。历史尺寸与操作顺序见[折叠与展开补测记录](../模拟器测试.md#iphone-duo-折叠与展开补测)。

## 能力预检与恢复路线

以下是回归执行计划。脚本和快捷入口的存在只说明有候选工具。每轮先在目标执行端确认能力，不能把 Mac 上的文件可读、浏览器联网或上次成功视为手机、扩展和 WebKit 已具备相同条件。

| 能力ID | 执行端与身份 | 探测阶段及动作 | 成功证据 | 受影响用例与步骤 | 恢复与复查 |
| --- | --- | --- | --- | --- | --- |
| C01 | 执行 Mac 与专用测试设备的授权操作员 | 写入前按[环境识别](#环境与权限)核对设备代号、系统、可用空间、运行时、已有版本和恢复权限。验证可读基线、存放脱敏证据及撤回本次变更 | 设备与版本清单、独占时间窗、可恢复的初始设置、分支隔离键 | 全部，第 5 节之前 | 不可隔离时只读。结束对照设置和残留清单，原端重新核验 |
| C02 | 测试设备上的主应用或扩展 | C01 后优先复用指定构建。确需安装时先确认签名、运行时、依赖网络及可回退版本，再按[项目说明](../../README.md)用 Xcode 指定设备。安装后检查实际 bundle、版本与启动参数 | 实际安装目标及签名代号，首启案在第 1 步才启动并确认前台进程 | 全部，触发前及首帧 | 仅还原专用设备本轮安装变更。没有恢复授权或基线版本时不覆盖已有安装 |
| C03 | Mac 样本目录与目标文件来源 | 先登记唯一目录前缀，再按[样本准备](#样本准备)生成所需样本或取本地原件。送入专用来源后按[核对方法](#数据核对与自动化)回读名称、字节数、摘要及类型 | 来源与原件可对应，负例只改指定条件，原始副本只读 | 有附件的第 5 节 | 比对原件，按目录和导出清单仅撤销本轮副本，包括中断时的部分文件 |
| C04 | 系统文件提供方与 HTMLReviewer | 检查文件菜单和目标构建声明，真实触发时观察 onOpenURL 和进程；仅内容独立案可使用支持的预览前态 | 接收 URL 代号、文件名、PID、可见内容相互匹配 | 主应用接收与本地阅读，第 1 步 | 关闭本轮窗口，检查回到指引，恢复调试变量 |
| C05 | 同一手机的来源、系统分享面板和 PreviewShare | 核对启用状态、已装扩展声明和来源的附件类型。正式操作时分别记录目标选择、提供方数量、交付回调、前台呈现与完成返回。系统过滤时停止在该层 | 同一来源和接收会话的时间顺序、标题与前台可操作控件 | 分享和交接步骤 | 收起面板与扩展，回原来源核对选中项，恢复原启用状态 |
| C06 | 当前预览的 WKWebView 与 Reader | 在目标窗口核对标题、锚点、脚本标记或屏幕状态。用前台录屏、无障碍检查器或[调试器](#公共测试能力)读回控件和历史 | 每次动作前后可核对同一页面，录屏时间连续 | 页面交互、查找和导航步骤 | 退出查找、全屏及子窗口，结束本次预览，确认下一次不串用 |
| C07 | 获准的目标调试进程与其容器 | 写入前确认能列出对应容器及父目录；首次交付时断点核对实际 UUID。按[文件检查](#数据核对与自动化)对比源与目标，扩展和主应用分列 | 同一容器有读取权限和阳性记录，能区分路径不存在与访问被拒绝 | 文件、关闭清理与故障步骤 | 先取证再移除断点。未返回 UUID 时只对独占时间窗新增目录做差集，禁止整库清空 |
| C08 | 同一真机微信或邮件测试身份 | T1。确认已登录的授权账号代号、来源版本、预置附件及下载状态，首用案不得提前打开目标应用 | 真实附件菜单、交付进程和原会话对应 | R002–R005、R048 的分享与返回 | 取消选中，返回原会话；不发送消息、不删来源资料 |
| C09 | 目标系统、同一设备的网络控制者 | 先记录连接设置和恢复通道。按步骤切换专用设备的无线与蜂窝连接，读回断网状态；模拟器若无法隔离，不断开共享 Mac 网络 | 设备设置、切换时刻和本地页面可见状态 | 离线、网络故障步骤 | 独立于网页恢复设备网络，原端核验恢复 |
| C10 | 授权站点管理端、设备 WebKit 或 Safari 窗口 | T2。部署前核验专属路径、TLS、授权、日志能力与回滚；部署后用同客户端不同批次验证资源和日志，正式批次不预热 | 路径与批次、状态码、前台消费结果和时间窗可关联 | R034–R038、R049、R052 的外部加载 | 先恢复缓存和延时，再撤下本轮文件，核对配置和基线，恢复环境变量 |
| C11 | 测试机或 Device Hub 的设备操作员 | 记录可用方向、外观、初始缩放。Duo 在目标模拟器枚举活动屏并确认姿态控件，普通手机不要求 Duo | 截图含活动报告，姿态、像素和窗口点数分别记录 | 缩放、布局、折叠步骤 | 对照基线还原姿态、缩放、方向锁、外观 |
| C12 | 调试员和隔离的文件提供方或子进程 | T3–T6。只核查本案故障是否可单独注入、定位、解除。无批准的手段时不尝试实际故障 | 已知目标标识、有效对照、撤销方式及可验证分支 | 故障注入前和恢复后 | 停止注入、恢复原提供方及调试器，再检查合法对照；不可批量结束进程 |
| C13 | 测试设备「文件」和核对 Mac | 确认导出目录独占且空，能从目标目录独立取回文件。面板取消时不选择实际目标 | 目录清单、最终文件名、字节及 SHA-256 | R032 导出和比对 | 只清理本轮导出件，核对原件不变 |
| C14 | Mac 文件层与 Xcode UI 测试目标 | 执行前确认 Python、swiftc、scheme、运行时及专用输出路径。选用[辅助命令](#数据核对与自动化)时才需要 | 记录断言名、构建、设备与本轮输出，区分文件层与应用层 | 索引 F、U、S 辅助步骤 | 留存脱敏报告，按记录的路径清理本轮临时产物，恢复启动变量 |

### 预检顺序和取证边界

1. C01 先预留 `run_id/用例/端代号/身份代号/分支/尝试号`，登记配置与目录基线、目标版本和撤销负责人。写入前确认每一项可在流程中断后独立回退。C02 复用构建时省去安装；没有服务端部署需求的本地用例跳过 C10。C14 是辅助证据，未依赖它的人工步骤不受影响。
2. 构造只到目标之前。独立功能案可直接准备有效预览；端到端案不得跳过系统交付、真实确认或进程切换。首次使用时预检只读系统配置，避免消耗冷启动。仅阻塞依赖失效能力的步骤，安全的独立项可继续。R007 与 R053 先后执行，各自独占同一窗口，不共用任务。
3. 先做本地规则，再做所选的跨端链路，最后按隔离能力做故障与恢复。每案结束先对账再清理。撤销不依赖下一步业务成功；若安装或样本生成在返回路径前中断，按预留前缀与写前清单定位增量，不能唯一归属就停止相关写入并告警。原端复查能力和基线后才可另开 run_id 补测。
4. **零事件**从触发前最后一条合法对照起，到目标回调结束、界面稳定且相关任务都已收敛为止。检查本次 PID、目录或站点批次，记录观察起止及前后阳性对照。目录无变化不能单独证明从未创建，需对照分支断点或完整事件记录。观测中断、日志不完整或任务未收敛时不得证明“未发生”。
5. **网络证据**按本轮 `v`、时间、目标域名与资源路径关联样本引用、实际请求、响应和页面消费。记录实测协议、可见连接 IP 与端口、方法、必要响应头、状态、次数和重试。b.html 不带批次时使用独占站点路径与同一窗口前后事件。地址栏不能证明连接 IP，站点看不到的缓存命中及本地失败独立记录。没有持久化服务；文件导出仍需从接收目录重读。非必要的不可观测字段写明限制，缺必需关联则 BLOCKED。

## 公共测试能力

以下路径均相对于仓库根目录。命令只在执行阶段使用，工具缺失时记录实际缺口。主应用与扩展的数据目录、生命周期相互独立。

| 能力 | 真实入口与调用顺序 | 查询方式及边界 |
| --- | --- | --- |
| 主应用接收 | [ReviewerApp.swift](../../App/ReviewerApp.swift) 中 `onOpenURL → Landing.open → Task.detached → Attachment.read` | 核对来源文件 URL、读取中状态和结果。被取消的旧任务即使晚到也应丢弃其副本，不能覆盖最新预览 |
| 扩展接收 | [ShareController.swift](../../Share/ShareController.swift) 从输入项收集提供方，核对数量为 1，再用 `loadFileRepresentation` 请求 `public.html`，在回调内复制，回主线程显示 | 在回调确认提供方数量、建议文件名、临时 URL 是否为空、错误分支。关闭通过 `completeRequest` 返回来源。系统筛选在应用分支之前 |
| 文件与清理 | [Attachment.swift](../../Shared/Attachment.swift) 检查本地 URL、后缀、常规文件、符号链接和字节数。成功复制到本次 UUID 目录，失败返回 `format / empty / unreadable` | 用下方文件层命令及 Xcode 断点比对原件、副本和关闭后的路径。正常退出检查 `discard()`，异常中断检查同一容器下次初始化的 `purge()` |
| 页面与导航 | [PreviewRoot.swift](../../Shared/PreviewRoot.swift) 选择错误页或 Reader。[Browser.swift](../../Shared/Browser.swift) 加载副本，观察 `isLoading / canGoBack / canGoForward` | Xcode 在 Browser 上下文检查 `po web.isLoading`、`po web.canGoBack`、`po web.canGoForward`，结合前台按钮、图表值、搜索结果和同一页面标记。普通外链应在独立 Safari 窗口展示 |
| 数据库、缓存、任务 | 仓库没有业务 DB、服务端缓存、API、RPC、MQ、计划任务或队列消费接口。异步工作是本地任务、文件提供方回调、WebKit 导航和页面资源加载 | 不编造表名、任务 ID 或查询语句。网页使用非持久化数据存储。用 State.html 可见值、临时目录 UUID 和重新打开的结果检查会话隔离 |
| 日志与 Trace | Xcode 调试控制台、测试报告中的附件和截图。模拟器使用下方日志命令 | 没有统一业务 Trace ID。用运行标识、时间窗、进程、样本摘要、临时 UUID、页面标记或请求批次关联；日志为空不能证明没有请求或副作用 |
| 数据准备与 Mock | [样本准备](#样本准备)生成独立文件，离线图表和演示文稿使用内嵌脚本。错误文件只用生成的副本 | 没有通用 Mock 后端。网络响应延迟、分享提供方返回空 URL 等缺口见[待确认事项](#待确认事项)。不得把一般断网当作特定 404 或空回调 |
| 自动化与恢复 | [数据核对与自动化](#数据核对与自动化)列出 XCTest 和 Swift 文件检查，恢复顺序见[清理与恢复](#清理与恢复) | 以用例的实际验收项为准。只有读代码、执行文件检查或仅见启动成功，都不能判业务用例通过 |

### 模拟器证据命令

在获准的测试 Mac 上从仓库根目录执行。先从列表选定测试设备，设置 `UDID`，在本轮私有证据目录设置 `OUT` 为不重复的文件路径前缀。使用 Duo 时从枚举结果选取当前屏的 `SCREEN`。日志按本轮开始与结束时间再次过滤，原始文件留在本地，引用前脱敏。

```sh
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
xcodebuild -version
xcrun simctl list devices available
# 设置 UDID、OUT 后按需执行。仅在本轮测试设备上取证。
xcrun simctl get_app_container "$UDID" com.jasper.HTMLReviewer data
xcrun simctl spawn "$UDID" log show --last 5m --style compact \
  --predicate 'process == "HTMLReviewer" OR process == "PreviewShare"' > "$OUT.log"
xcrun simctl io "$UDID" enumerate
# 核对 SCREEN 后截图
xcrun simctl io "$UDID" screenshot --display="$SCREEN" "$OUT.png"
```

## 异步等待与取证

表中为手工回归的建议观察预算，非产品性能承诺。计时从触发开始，单次动作只触发一次。UI 自动化沿用 [ReaderTests.swift](../../UITests/ReaderTests.swift) 各断言的实际超时，保留超时步骤及错误信息。

| 链路 | 完成条件 | 观察间隔 | 最大等待 |
| --- | --- | --- | --- |
| 文件交接、复制、扩展呈现 | 正确进程出现目标文件名与可操作的正文，或指定错误页，记录本次副本标识 | 1 秒 | 30 秒 |
| 刷新、脚本与网络资源 | 加载结束并出现指定业务值，或出现指定资源失败反馈。外部请求按本次批次与时间匹配 | 1 秒 | 30 秒，故意延迟另记计划值 |
| 搜索、导航、旋转、折叠 | 目标控件可点，计数或布局连续两次观察稳定，且当前段落、筛选和历史可核对 | 0.5 秒 | 10 秒 |
| 关闭或重启清理 | 对应进程已关闭预览或完成初始化，且指定 UUID 目录消失 | 1 秒 | 10 秒 |

超时先截图并保存最后状态，不通过反复刷新、重启或手工删副本制造通过结果。已确认错误内容、崩溃、原件变化等按 FAIL 处理。单纯等待超时且不能归因时记 BLOCKED。必要时另开一次带独立标识的复现，记录失败和重试两次结果。调试暂停时间单列。

## 清理与恢复

1. 先保存必要证据，退出搜索、分享面板、独立浏览窗口及预览。分别检查主应用和扩展本次 UUID，确认原件位置、字节数和摘要。正常关闭的清理必须在下次启动前核对。
2. 恢复网络、外观、方向锁定、Duo 姿态、断点、线程暂停设置、Scheme 变量与授权测试站配置，对照基线复核。关闭本轮调试会话。只移除明确属于本轮的生成目录、测试导出件和临时构建产物，保留授权的脱敏证据。
3. 遇到归属不明、共享环境或清理失败立即停下相关操作，记录残留对象代号、影响范围和处理人。产品未按必需标准清理记 FAIL。环境恢复未完成单独报告，不得清空整个沙盒、重置用户设备或删除原附件。

## 样本准备

在仓库根目录用 Python 3 运行下面的命令。每次生成新的 `review-*` 目录，终端第一行是路径。A 指[原始报告](../../App/Sample.html)，B 指 B.htm。长文件名样本以前缀“年度分析报告”识别。相邻图片测试第二轮才把备用中的 neighbor.svg 复制到 Missing.html 旁。大文件用于手动取消与并发替换测试。

仅 T2 扩展场景另需可控的 HTTPS 静态测试站。先生成一次，把生成目录的 `site/` 内四个文件放在获准使用的测试站同一目录。不要上传其他样本。再设置 `export REVIEW_SITE='https://你的测试域名/目录'` 并重新生成，使用新目录中的 Online.html、Broken.html、Links.html。每次离线首开都换批次，同端预检用不同批次。确保脚本和图片 MIME 正确、missing.svg 返回 404、a.html 能跳 b.html。若明确纳入范围且无相应站点或服务，相关变体记 BLOCKED。恢复后撤销测试站延迟设置并执行 `unset REVIEW_SITE`。

```sh
python3 - <<'PY'
from pathlib import Path
import tempfile, zipfile, uuid, os
from urllib.parse import urlsplit

root = Path(tempfile.mkdtemp(prefix="review-", dir=".")).resolve()
print(root)
src = Path("App/Sample.html").read_bytes()
for name in ["Sample.html","报告.html","报告.htm","报告.HTML","报告.HtM","A/报告.html",
             "年度分析报告-"+"山野徒步数据汇总"*10+"-最终稿.html"]:
    p = root/name
    p.parent.mkdir(exist_ok=True)
    p.write_bytes(src)
(root/"空文件.htm").touch()
(root/"Folder.html").mkdir()
with zipfile.ZipFile(root/"报告.zip","w") as z:
    z.writestr("index.html",src)
(root/"Large.html").write_bytes(src+b"<!--"+b"x"*(32*1024*1024)+b"-->")
base = '<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><style>body{background:#fff;color:#000;font:18px/1.6 sans-serif}button{padding:10px}p{margin:24px 0}</style>'
mark = '<div>页面标记 <span id="stamp"></span></div><script>document.getElementById("stamp").textContent=Date.now()</script>'
def page(name, html):
    p = root/name
    p.parent.mkdir(exist_ok=True)
    p.write_text(base+html,encoding="utf8")
for name in ["B.htm","B/报告.html","Lost.html"]:
    page(name,"<h1>B-204</h1>")
def svg(label):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 300 100"><rect width="300" height="100" fill="blue"/><text x="5" y="55" fill="white">L</text><text x="110" y="55" fill="white">{label}</text><text x="282" y="55" fill="white">R</text></svg>'
(root/"备用").mkdir()
(root/"备用/neighbor.svg").write_text(svg("NEIGHBOR"))
page("Missing.html",'<h1>LOCAL-OK</h1><img src="neighbor.svg"><p style="margin-top:100vh">END</p>')
longtext = ''.join(f'<p style="min-height:90px">第 {i:02} 段 {"青桐" if i in (5,30,55) else "山谷"}</p>' for i in range(1,61))+"END-60"
page("Offline.html",svg("IMG-42")+'<table><tr><td>总计</td><td>42</td></tr></table>'+longtext)
page("Theme.html",'<style>body:before{content:"LIGHT"}@media(prefers-color-scheme:dark){body{background:#111;color:white}body:before{content:"DARK"}}</style>'+longtext)
page("Gestures.html",'<div style="height:140px;overflow:auto">'+''.join(f'<div>列表项 {i}</div>' for i in range(1,30))+'</div><input type="range" value="10" oninput="this.nextElementSibling.value=this.value"><output>10</output>'+longtext)
page("State.html",mark+'''<input id="field"><button id="save">记住</button><output id="value">未初始化</output>
<script>const out=document.querySelector("#value");try{out.value=localStorage.getItem("probe")||"空";
document.querySelector("#save").onclick=()=>{localStorage.setItem("probe",document.querySelector("#field").value);out.value=localStorage.getItem("probe")}}catch(e){out.value="存储不可用"}</script>''')
page("Slides.html",'''<style>body{overflow:hidden;text-align:center;margin-top:20vh}</style>
<h2 id="slide"></h2><button id="prev">上一页</button><button id="next">下一页</button>
<script>let i=1;function draw(){slide.textContent=i+"/3";prev.disabled=i===1;next.disabled=i===3}
prev.onclick=()=>{i--;draw()};next.onclick=()=>{i++;draw()};draw()</script>''')
chart = '''const box=document.querySelector("#chart");
box.innerHTML='<button id="year">全年</button><button id="first">第一季度</button><div id="sum"></div><div id="bars"></div><div id="detail"></div>';
function draw(data){
const bars=box.querySelector("#bars"),detail=box.querySelector("#detail");
bars.replaceChildren();detail.textContent="";
box.querySelector("#sum").textContent="总计 "+data.reduce((a,b)=>a+b,0);
data.forEach((v,i)=>{let b=document.createElement("button");b.textContent="Q"+(i+1);
b.style.cssText="background:navy;color:white;margin:3px;height:"+(30+v*2)+"px";
b.onclick=()=>detail.textContent=b.textContent+"="+v;bars.append(b)})}
box.querySelector("#year").onclick=()=>draw([10,20,30,40]);
box.querySelector("#first").onclick=()=>draw([10]);draw([10,20,30,40]);'''
container = mark+'<div id="chart"></div>'
page("Chart.html",container+'<script>'+chart+'</script>')
site = root/"site"
site.mkdir()
(site/"chart.js").write_text(chart)
(site/"image.svg").write_text(svg("NET-42"))
page("site/a.html",'<h1>A</h1><a href="b.html">进入 B</a>')
page("site/b.html","<h1>B</h1>")
host = os.environ.get("REVIEW_SITE","").rstrip("/")
if host:
    assert urlsplit(host).scheme=="https" and urlsplit(host).hostname
    batch = uuid.uuid4().hex
    print("批次",batch)
    for filename,pic in [("Online.html","image"),("Broken.html","missing")]:
        page(filename,'OFFLINE-OK'+container+f'<img width="220" src="{host}/{pic}.svg?v={batch}"><script src="{host}/chart.js?v={batch}"></script>')
    page("Links.html",'''<button onclick="this.textContent='112.0'">查看秋季</button>''' + ''.join(
        f'<p><a {target} href="{url}/a.html?v={batch}-{k}">{label}</a></p>'
        for k,(url,target,label) in enumerate([(host,"","普通 HTTPS"),(host,'target="_blank"',"新窗口"),(host.replace("https:","http:",1),"","HTTP")]))+longtext)
else:
    print("未设置 REVIEW_SITE，只生成本地样本和站点文件。")
PY
```

## 数据核对与自动化

在项目根目录执行以下命令。UDID 从可用设备列表复制。文件层命令测试后缀、空文件、格式拒绝、内容一致性及副本清理。该程序的 .zip 样本只是改了后缀，真实压缩包与目录另测。

```sh
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
xcrun simctl list devices available
work=$(mktemp -d)
swiftc Shared/Attachment.swift Tests/FileChecks.swift -o "$work/check" && "$work/check"
# 先设置 UDID，再运行
xcodebuild -scheme HTMLReviewer -destination "platform=iOS Simulator,id=$UDID" -parallel-testing-enabled NO test
```

- [testReader 和 testShare](../../UITests/ReaderTests.swift)使用模拟器 Debug 启动变量。前者覆盖筛选、全屏中心点、旋转、刷新、页内导航、调出搜索和关闭；后者验证从分享面板进入扩展。testReader 使用 Sample.html，不验证 Chart.html 的具体图表数值。仅调出搜索不能证明搜索计数正确。旋转指令不能证明 Duo 展开。保留本轮 xcresult 和断言截图。
- 比对两份文件时设置 `ORIGINAL`、`EXPORTED` 为完整路径，执行 `wc -c "$ORIGINAL" "$EXPORTED"` 和 `shasum -a 256 "$ORIGINAL" "$EXPORTED"`，分别核对每行字节数与摘要，同时检查文件名及原件位置。记录原件操作前的基线。
- 模拟器主应用可用 `xcrun simctl get_app_container "$UDID" com.jasper.HTMLReviewer data` 获取容器。扩展须在 PreviewShare 进程中查看。可在 [Attachment.read](../../Shared/Attachment.swift) 成功返回处用调试器 `po file.url.path`，记录 `tmp/HTMLPreviews/<UUID>/<原名>`，再查同一目录。若无权观察，清理项记 BLOCKED。不要手动清空目录后验收。
- 验证真实 ZIP 和目录的格式分支时，设 `FIXTURES` 为生成目录绝对路径，用下列只读检查。它只验证文件读取层，UI 错误页另行观察。

```sh
work=$(mktemp -d)
cat > "$work/main.swift" <<'SWIFT'
import Foundation
for path in CommandLine.arguments.dropFirst() {
    precondition(FileManager.default.fileExists(atPath: path))
    guard case .failure(.format) = Attachment.read(URL(fileURLWithPath: path)) else { fatalError(path) }
    print("格式拒绝通过", path)
}
SWIFT
swiftc Shared/Attachment.swift "$work/main.swift" -o "$work/formats" && "$work/formats" "$FIXTURES/报告.zip" "$FIXTURES/Folder.html"
```

## 结果记录

### 检查项与验收项映射

每份正文第 7 节列出检查项，第 8 节给出验收映射，第 10 节提供空白模板。运行结果另存，不回填模板。

1. 新增数据观测分配 `Rxxx-D01` 等编号，新增验收分配 `Rxxx-A01` 等编号。已有编号保持稳定，操作顺序变化后核对所有引用。
2. 每条必需验收必须有关联证据，包含预期变化与不应发生的副作用。自己能观察到的部分不能代表整条规则。按用例已写明的可判定预期验收。需求中的建议或未确认阈值单列观察，不自行设为发布限制。必要规则无法确定时标 TODO 并转 NOT_READY。
3. 同一步骤和判定的多个输入按变体分行。判定不同的正常、异常和边界分开记录。示例如下，均为预期，非实测数据。

| 检查项 ID | 数据来源 | 对象及查询条件 | 查询方式 | 预期数据或变化 | 检查时机 |
| --- | --- | --- | --- | --- | --- |
| R033-D01 | 主应用前台 | 本轮 Sample.html | 核对里程和按钮 | 326.8 → 112.0，出现已选秋季 | 分享前 |
| R033-D02 | PreviewShare 前台 | 同一轮分享的文件名、可操作按钮 | 核对前台窗口截图与控件 | Sample.html、326.8、查看秋季可点 | 扩展加载完成后 |
| R033-D03 | 主应用原页面 | 同一原报告 | 关闭扩展并收起面板，核对原页 | 仍是 112.0 和已选秋季 | 返回后 |

| 验收项 ID | 验收内容 | 关联检查项 ID | 明确判定规则 | 必须通过 |
| --- | --- | --- | --- | --- |
| R033-A01 | 分享的是原始报告 | R033-D01、R033-D02 | 原页已筛选，扩展中同名报告显示全年默认值且可操作 | 是 |
| R033-A02 | 返回保留原页 | R033-D01、R033-D03 | 原预览仍打开，前后筛选值相同 | 是 |

### 结果规则

就绪状态描述执行条件，结果描述本轮验证。计划中的空白或“未测”表示尚未执行，不算 PASS，也不自动算 SKIPPED。按用例、设备、入口及输入变体分别判定。

| 状态 | 判定 |
| --- | --- |
| FAIL | 任一必需项有证据证实失败，即使其他项阻塞也保留失败。无需等待复现第二次 |
| BLOCKED | 没有已证实的必需失败，但范围内至少一项必要验证缺少条件或证据 |
| PASS | 本轮选定范围全部必需项都有实际通过证据，必要步骤、全部选定变体及必要清理均已完成。仅有 HTTP 200、脚本退出码或历史记录不够 |
| SKIPPED | 明确按本轮范围或用户指令跳过，写明依据。不得把条件不足当作主动跳过 |

按范围汇总时优先报告 FAIL，再报告 BLOCKED。全部明确跳过时汇总 SKIPPED。仅部分变体通过只能报告其局部结果，不能据此声明整例或全量通过。

已证实违反产品时限计 FAIL。观察预算先到且证据不足计 BLOCKED。清理失败独立告警，暂停受污染操作，保留已证实的失败。仅当条件已改变、原端已恢复且副作用可追踪时重测，保留首轮与补测 run_id 和原证据，结果不回写用例。

### 统计与跨轮交接

按用例 ID 和执行端去重，注明采纳的轮次，分列独立功能和端到端。汇总前先合并该端所有适用变体。计划排除项列出依据，阻塞和未开始均未完成判定。手工计算下表，分母为零填 N/A。

| 指标 | 计算方式 |
| --- | --- |
| 通过率 | PASS / (PASS + FAIL + BLOCKED) |
| 执行覆盖率 | 实际开始目标步骤的用例数 / 适用计划数。包含开始后阻塞，排除仅做预检 |
| 已判定通过率 | PASS / (PASS + FAIL) |

### 空白报告模板

复制到本轮独立报告。模板不得保存运行结果或明文凭证。

- 运行标识 run_id、类型、执行端、执行人代号、时间窗、范围与跳过依据、构建号及源码快照
- 型号、系统版本、入口进程、配置、网络、姿态、样本批次与摘要
- 业务关联标识用副本 UUID、页面标记或请求批次的脱敏代号。没有服务端 Trace ID 时填“不适用”

| 步骤 | 目标和工具 | 输入及来源 | 预期输出与后续用途 | 实际输出及时间 |
| --- | --- | --- | --- | --- |
| | | | | |

| 验收项 ID | 变体及检查项 ID | 必需 | 预期 | 实际 | 脱敏证据 | 状态 |
| --- | --- | --- | --- | --- | --- | --- |
| | | | | | | |

- 最终状态、失败或阻塞原因、最短复现步骤、关联缺陷及复测编号
- 清理状态、恢复验证、残留影响与跟进人。截图遮挡账号、消息、路径、设备标识和访问令牌。不得公开原始日志或未脱敏的 xcresult。

## 待确认事项

默认执行**本地回归**。已确认目前没有微信与邮件真机测试环境或受控联网测试站。两者均不作为本地回归前提。索引保留真实来源和联网需求，只有明确选择对应扩展场景时才需准备这些资源。

| 代号 | 适用用例 | 当前缺口与恢复条件 |
| --- | --- | --- |
| T1 | R002–R005、R048 | TODO 仅在要求真实来源回归时确认可用的已登录测试设备和预置附件。R006、R033 可验证本地交接和扩展，不能证明特定客户端可用 |
| T2 | R034–R038、R049、R052 | TODO 扩展回归需要获准的静态站点、按批次核对的请求记录，按用例另需延迟响应、404 或 HTTP 路径。R020 可验离线图表，不能证明外部请求 |
| T3 | R007、R011、R053 | TODO 确认如何在安全的调试会话中只暂停读取任务或使提供方路径失效。普通断点暂停全进程不能证明可取消，不能移动真实原件 |
| T4 | R046 | TODO 确认能唯一辨认并安全停止本轮专属 WebContent 进程的工具和权限。禁止按进程名批量结束 |
| T5 | R047 | TODO 缺少可声明 public.html 并稳定返回空文件 URL 的测试提供方。不能用空文件或应用内方法调用代替 |
| T6 | R050、R051 | TODO 须有经过授权且能经系统入口实际送达负例的测试来源，能观察接收分支及撤销配置。普通分享菜单可能在交付前过滤。 |

## 用例索引

- **READY** 表示按已写明的前提，有可操作链路和可观察的必需结果，可安排手测。具体设备、权限和样本在执行前再核验。**NOT_READY** 表示完整用例仍有必需缺口，见 T1–T6。补齐后先更新索引再纳入完整计划。两种状态都不代表已执行。
- **本地范围**只选 READY 用例，包含 R015 和 R028。微信、邮件、网络站点和未具备的故障模拟能力均不作为前提。明确按本地范围执行时，其他项按范围记 SKIPPED。若指定全量，无法取得必需证据且没有已证实失败的项记 BLOCKED。
- **依赖用例**只列硬依赖，特殊条件另见资源列。无前置表示可独立准备初始状态，不要求先跑其他编号。**辅助检查**列中 F 表示 FileChecks 或格式分支检查，U 表示 testReader 中的相关步骤，S 表示 testShare。它们只提供部分证据。“手测”表示没有对应业务自动化。当前没有一项可只凭现有脚本结果自动签收全部变体。
- 按[目录与命名](#目录与命名)分配新编号。新增或迁移用例按基本信息、测试目标、业务触发链路、前置条件、测试数据准备、测试执行步骤、数据检查项、验收标准、清理与恢复、结果记录模板、待确认事项十一节维护。同步更新需求对照、依赖和辅助检查。静态核对文件唯一、链接存在、依赖无环、每条必需验收均有检查项以及 TODO 与就绪状态一致。

本地执行 R019、R020 时，用专用测试设备的网络设置核实飞行模式已开启、无线局域网和蜂窝数据已关闭，记录设置与打开本地附件的时间。R019 中的站点探测只作可选佐证。模拟器若无法证明已断网，改用离线测试设备或记录 BLOCKED，不要求配置微信或测试邮件。

合计 53 项，独立功能 20 项，端到端 33 项。READY 34 项，NOT_READY 19 项。无硬依赖，全部需要人工验收。

- READY　R001、R006、R008、R009、R010、R012、R013、R014、R015、R016、R017、R018、R019、R020、R021、R022、R023、R024、R025、R026、R027、R028、R029、R030、R031、R032、R033、R039、R040、R041、R042、R043、R044、R045
- NOT_READY　R002、R003、R004、R005、R007、R011、R034、R035、R036、R037、R038、R046、R047、R048、R049、R050、R051、R052、R053

### entry

| 用例ID | 名称 | 接口组 | 模块 | 场景 | 类型 | 优先级 | 就绪状态 | 相对文件链接 | 依赖用例 | 资源 | 辅助检查 | 需求 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R001 | 直接启动与首次使用 | entry | 入口 | 正常流程 | 独立功能 | P0 | READY | [直接启动与首次使用](cases/entry/case_001_first_launch.md) | 无 | 无 | 手测 | 7 |
| R002 | 微信附件冷启动 | entry | 入口 | 集成 | 端到端 | P0 | NOT_READY | [微信附件冷启动](cases/entry/case_002_wechat_cold.md) | 无 | T1 | 手测 | 1 |
| R003 | 微信附件热启动 | entry | 入口 | 集成 | 端到端 | P0 | NOT_READY | [微信附件热启动](cases/entry/case_003_wechat_warm.md) | 无 | T1 | 手测 | 1、7 |
| R004 | 邮件附件首次打开 | entry | 入口 | 集成 | 端到端 | P0 | NOT_READY | [邮件附件首次打开](cases/entry/case_004_mail_first.md) | 无 | T1 | 手测 | 1、4 |
| R005 | 邮件中连续打开不同附件 | entry | 入口 | 集成 | 端到端 | P0 | NOT_READY | [邮件中连续打开不同附件](cases/entry/case_005_mail_sequence.md) | 无 | T1 | 手测 | 1 |
| R006 | 文件打开与分享扩展分流 | entry | 入口 | 集成 | 端到端 | P0 | READY | [文件打开与分享扩展分流](cases/entry/case_006_file_handoff.md) | 无 | 文件提供方 | 手测 | 1、4 |
| R007 | 加载阶段取消与重新打开 | entry | 入口 | 边界 | 端到端 | P1 | NOT_READY | [加载阶段取消与重新打开](cases/entry/case_007_cancel_read.md) | 无 | T3 | 手测 | 7 |
| R008 | 同名文件切换 | entry | 入口 | 边界 | 端到端 | P1 | READY | [同名文件切换](cases/entry/case_008_same_filename.md) | 无 | 同名副本 | 手测 | 1、4、7 |
| R053 | 新附件抢先完成时忽略旧结果 | entry | 入口 | 并发替换 | 端到端 | P1 | NOT_READY | [新附件抢先完成时忽略旧结果](cases/entry/case_053_superseded_read.md) | 无 | T3 | 手测 | 1、7 |

### attachments

| 用例ID | 名称 | 接口组 | 模块 | 场景 | 类型 | 优先级 | 就绪状态 | 相对文件链接 | 依赖用例 | 资源 | 辅助检查 | 需求 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R009 | 支持的后缀与中文文件名 | attachments | 文件 | 边界 | 端到端 | P0 | READY | [支持的后缀与中文文件名](cases/attachments/case_009_extensions.md) | 无 | 无 | F + 手测 | 17 |
| R010 | 空文件提示和恢复 | attachments | 文件 | 异常恢复 | 端到端 | P0 | READY | [空文件提示和恢复](cases/attachments/case_010_empty_file.md) | 无 | 调试容器 | F + 手测 | 3 |
| R011 | 文件在读取前失效 | attachments | 文件 | 异常恢复 | 端到端 | P1 | NOT_READY | [文件在读取前失效](cases/attachments/case_011_missing_file.md) | 无 | T3 | 手测 | 3 |
| R012 | ZIP 与文件夹的入口筛选 | attachments | 文件 | 异常恢复 | 端到端 | P1 | READY | [ZIP 与文件夹的入口筛选](cases/attachments/case_012_unsupported_input.md) | 无 | 无 | F + 手测 | 17 |
| R013 | 多附件分享入口筛选 | attachments | 文件 | 异常恢复 | 端到端 | P1 | READY | [多附件分享入口筛选](cases/attachments/case_013_multiple_items.md) | 无 | 多选入口 | 手测 | 17 |
| R014 | 缺失本地资源及相邻文件隔离 | attachments | 文件 | 异常恢复 | 独立功能 | P1 | READY | [缺失本地资源及相邻文件隔离](cases/attachments/case_014_missing_assets.md) | 无 | 无 | 手测 | 18 |
| R051 | 应用收到不支持的格式 | attachments | 文件 | 异常拦截 | 端到端 | P1 | NOT_READY | [应用收到不支持的格式](cases/attachments/case_051_delivered_format.md) | 无 | T6 | 手测 | 17 |

### session

| 用例ID | 名称 | 接口组 | 模块 | 场景 | 类型 | 优先级 | 就绪状态 | 相对文件链接 | 依赖用例 | 资源 | 辅助检查 | 需求 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R015 | 原件完整与正常关闭清理 | session | 会话 | 状态与隔离 | 端到端 | P0 | READY | [原件完整与正常关闭清理](cases/session/case_015_close_cleanup.md) | 无 | 双容器 | F + 手测 | 4、7 |
| R016 | 后台切换保留会话 | session | 会话 | 状态与隔离 | 端到端 | P1 | READY | [后台切换保留会话](cases/session/case_016_background_resume.md) | 无 | 调试器 | 手测 | 7、10 |
| R017 | 意外退出后清理 | session | 会话 | 异常恢复 | 端到端 | P1 | READY | [意外退出后清理](cases/session/case_017_interrupted_exit.md) | 无 | 双容器 | 手测 | 7 |
| R018 | 网页会话隔离 | session | 会话 | 边界 | 端到端 | P1 | READY | [网页会话隔离](cases/session/case_018_web_storage.md) | 无 | 网页存储 | 手测 | 4、7 |
| R048 | 关闭后从微信重分享原件 | session | 会话 | 集成 | 端到端 | P0 | NOT_READY | [关闭后从微信重分享原件](cases/session/case_048_wechat_reopen.md) | 无 | T1 | 手测 | 4、7 |

### rendering

| 用例ID | 名称 | 接口组 | 模块 | 场景 | 类型 | 优先级 | 就绪状态 | 相对文件链接 | 依赖用例 | 资源 | 辅助检查 | 需求 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R019 | 离线图文与表格 | rendering | 渲染 | 正常流程 | 独立功能 | P0 | READY | [离线图文与表格](cases/rendering/case_019_offline_content.md) | 无 | 离线 | 手测 | 2 |
| R020 | 离线交互图表筛选 | rendering | 渲染 | 正常流程 | 独立功能 | P0 | READY | [离线交互图表筛选](cases/rendering/case_020_chart_filter.md) | 无 | 离线 | 手测 | 5 |
| R021 | 演示文稿翻页 | rendering | 渲染 | 正常流程 | 独立功能 | P0 | READY | [演示文稿翻页](cases/rendering/case_021_slides.md) | 无 | 无 | 手测 | 6 |
| R022 | 双指缩放和水平平移 | rendering | 渲染 | 边界 | 独立功能 | P1 | READY | [双指缩放和水平平移](cases/rendering/case_022_pinch_zoom.md) | 无 | 双指手势 | 手测 | 2、19 |

### reader

| 用例ID | 名称 | 接口组 | 模块 | 场景 | 类型 | 优先级 | 就绪状态 | 相对文件链接 | 依赖用例 | 资源 | 辅助检查 | 需求 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R023 | 工具栏自动收起和恢复 | reader | 工具栏 | 正常流程 | 独立功能 | P0 | READY | [工具栏自动收起和恢复](cases/reader/case_023_scroll_bars.md) | 无 | 无 | 手测 | 8 |
| R024 | 内部手势不误收栏 | reader | 工具栏 | 边界 | 独立功能 | P1 | READY | [内部手势不误收栏](cases/reader/case_024_nested_gestures.md) | 无 | 无 | 手测 | 8 |
| R025 | 手动全屏与按钮对齐 | reader | 工具栏 | 正常流程 | 独立功能 | P0 | READY | [手动全屏与按钮对齐](cases/reader/case_025_fullscreen_alignment.md) | 无 | 控件坐标 | U + 手测 | 9、21 |
| R026 | 无滚动文稿退出全屏 | reader | 工具栏 | 边界 | 独立功能 | P0 | READY | [无滚动文稿退出全屏](cases/reader/case_026_slide_fullscreen.md) | 无 | 无 | 手测 | 6、9 |
| R027 | 锚点后退与前进 | reader | 工具栏 | 正常流程 | 独立功能 | P0 | READY | [锚点后退与前进](cases/reader/case_027_anchor_history.md) | 无 | 无 | U + 手测 | 10 |
| R028 | 刷新恢复初始状态 | reader | 工具栏 | 正常流程 | 独立功能 | P0 | READY | [刷新恢复初始状态](cases/reader/case_028_reload.md) | 无 | 无 | U + 手测 | 11 |
| R029 | 正文搜索与结果导航 | reader | 工具栏 | 正常流程 | 独立功能 | P0 | READY | [正文搜索与结果导航](cases/reader/case_029_find_text.md) | 无 | 无 | U + 手测 | 12 |
| R030 | 搜索零结果和重新输入 | reader | 工具栏 | 边界 | 独立功能 | P1 | READY | [搜索零结果和重新输入](cases/reader/case_030_find_empty.md) | 无 | 无 | 手测 | 12 |
| R049 | 加载期间禁止重复刷新 | reader | 工具栏 | 边界 | 端到端 | P0 | NOT_READY | [加载期间禁止重复刷新](cases/reader/case_049_reload_while_loading.md) | 无 | T2 | 手测 | 11 |

### sharing

| 用例ID | 名称 | 接口组 | 模块 | 场景 | 类型 | 优先级 | 就绪状态 | 相对文件链接 | 依赖用例 | 资源 | 辅助检查 | 需求 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R031 | 取消分享保留现场 | sharing | 分享 | 状态与隔离 | 端到端 | P0 | READY | [取消分享保留现场](cases/sharing/case_031_cancel_share.md) | 无 | 无 | 手测 | 13 |
| R032 | 分享原件字节一致 | sharing | 分享 | 状态与隔离 | 端到端 | P0 | READY | [分享原件字节一致](cases/sharing/case_032_export_original.md) | 无 | 独立导出目录 | 手测 | 4、13 |
| R033 | 分享扩展接收与返回 | sharing | 分享 | 集成 | 端到端 | P0 | READY | [分享扩展接收与返回](cases/sharing/case_033_share_roundtrip.md) | 无 | 扩展已启用 | S + 手测 | 1、13 |
| R047 | 分享提供方未交付附件 | sharing | 异常恢复 | 异常恢复 | 端到端 | P1 | NOT_READY | [分享提供方未交付附件](cases/sharing/case_047_provider_failure.md) | 无 | T5 | 手测 | 3 |
| R050 | 扩展收到多附件时拒绝 | sharing | 文件 | 异常拦截 | 端到端 | P1 | NOT_READY | [扩展收到多附件时拒绝](cases/sharing/case_050_delivered_multiple.md) | 无 | T6 | 手测 | 17 |

### network

| 用例ID | 名称 | 接口组 | 模块 | 场景 | 类型 | 优先级 | 就绪状态 | 相对文件链接 | 依赖用例 | 资源 | 辅助检查 | 需求 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R034 | 默认加载在线图表 | network | 联网 | 集成 | 端到端 | P0 | NOT_READY | [默认加载在线图表](cases/network/case_034_online_chart.md) | 无 | T2 | 手测 | 14 |
| R035 | 断网降级和恢复刷新 | network | 联网 | 异常恢复 | 端到端 | P0 | NOT_READY | [断网降级和恢复刷新](cases/network/case_035_offline_retry.md) | 无 | T2 | 手测 | 15 |
| R036 | 单个在线资源失败 | network | 联网 | 异常恢复 | 端到端 | P1 | NOT_READY | [单个在线资源失败](cases/network/case_036_broken_image.md) | 无 | T2 | 手测 | 15、18 |
| R037 | 独立外链与返回 | network | 联网 | 集成 | 端到端 | P0 | NOT_READY | [独立外链与返回](cases/network/case_037_external_navigation.md) | 无 | T2 | 手测 | 16 |
| R038 | 外链失败后联网重试 | network | 联网 | 异常恢复 | 端到端 | P1 | NOT_READY | [外链失败后联网重试](cases/network/case_038_external_failure.md) | 无 | T2 | 手测 | 16 |
| R052 | 外链失败后直接关闭 | network | 联网 | 异常返回 | 端到端 | P1 | NOT_READY | [外链失败后直接关闭](cases/network/case_052_dismiss_failed_link.md) | 无 | T2 | 手测 | 16 |

### layout

| 用例ID | 名称 | 接口组 | 模块 | 场景 | 类型 | 优先级 | 就绪状态 | 相对文件链接 | 依赖用例 | 资源 | 辅助检查 | 需求 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R039 | 手机长文件名与屏幕安全区 | layout | 设备 | 边界 | 独立功能 | P0 | READY | [手机长文件名与屏幕安全区](cases/layout/case_039_phone_layout.md) | 无 | 窄屏及开孔机型 | 手测 | 19 |
| R040 | iPad 宽屏与旋转 | layout | 设备 | 兼容 | 独立功能 | P0 | READY | [iPad 宽屏与旋转](cases/layout/case_040_ipad_layout.md) | 无 | iPad | 手测 | 19、21 |
| R041 | 系统外观与网页配色 | layout | 设备 | 兼容 | 独立功能 | P1 | READY | [系统外观与网页配色](cases/layout/case_041_appearance.md) | 无 | 系统外观 | 手测 | 20 |
| R042 | 全屏旋转不重载 | layout | 设备 | 兼容 | 独立功能 | P0 | READY | [全屏旋转不重载](cases/layout/case_042_rotation.md) | 无 | 旋转 | 手测 | 21 |
| R043 | Duo 完全展开与方向切换 | layout | 设备 | 兼容 | 独立功能 | P0 | READY | [Duo 完全展开与方向切换](cases/layout/case_043_duo_rotation.md) | 无 | Duo | 手测 | 19、21 |
| R044 | Duo 全屏折叠再展开 | layout | 设备 | 状态与隔离 | 端到端 | P0 | READY | [Duo 全屏折叠再展开](cases/layout/case_044_duo_fold.md) | 无 | Duo | 手测 | 9、10、21 |
| R045 | Duo 外屏起步与半展开 | layout | 设备 | 边界 | 端到端 | P1 | READY | [Duo 外屏起步与半展开](cases/layout/case_045_duo_partial.md) | 无 | Duo | 手测 | 19、21 |

### recovery

| 用例ID | 名称 | 接口组 | 模块 | 场景 | 类型 | 优先级 | 就绪状态 | 相对文件链接 | 依赖用例 | 资源 | 辅助检查 | 需求 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R046 | 网页进程中断与恢复 | recovery | 异常恢复 | 异常恢复 | 独立功能 | P1 | NOT_READY | [网页进程中断与恢复](cases/recovery/case_046_web_content_exit.md) | 无 | T4 | 手测 | 11 |

## 规则覆盖表

[需求文档](../需求文档.md)中的首轮验收序号用于定位功能。每行链接到实现依据及可证伪的具体断言。并发替换和故障注入属于基于实现的风险补充，未确认发生过缺陷。默认按指定构建、单个本地附件及各案列明的配置执行，特殊来源和负例单列。就绪只说明设计可执行。

| 功能或规则及依据 | 适用范围 | 状态转换与场景 | 用例ID | 验收项ID | 缺口或排除原因 |
| --- | --- | --- | --- | --- | --- |
| [直接启动与首次使用](cases/entry/case_001_first_launch.md) · 需求 7 | iOS/iPadOS 17+·本地测试用户 · 独立功能 | 正常流程 · 桌面图标 → 主应用 → 分享指引 | R001 | R001-A01, R001-A02 | READY |
| [微信附件冷启动](cases/entry/case_002_wechat_cold.md) · 需求 1 | iOS 17+ 真机·微信测试用户 · 端到端 | 集成 · 微信会话 → 附件 → 分享或用其他应用打开 → HTML Reviewer | R002 | R002-A01, R002-A02 | NOT_READY · T1 需获准真机账号及已下载的测试附件。 |
| [微信附件热启动](cases/entry/case_003_wechat_warm.md) · 需求 1、7 | iOS 17+ 真机·微信测试用户 · 端到端 | 集成 · 主应用已运行 → 微信分享第二份报告 → 预览 | R003 | R003-A01, R003-A02 | NOT_READY · T1 需获准真机账号及已下载的测试附件。 |
| [邮件附件首次打开](cases/entry/case_004_mail_first.md) · 需求 1、4 | iOS 17+ 真机·邮件测试用户 · 端到端 | 集成 · 邮件 → 已下载附件 → 系统分享 → 分享扩展 | R004 | R004-A01 | NOT_READY · T1 需获准真机账号及已下载的测试附件。 |
| [邮件中连续打开不同附件](cases/entry/case_005_mail_sequence.md) · 需求 1 | iOS 17+ 真机·邮件测试用户 · 端到端 | 集成 · 主应用在后台 → 同一邮件分别分享 A 和 B → 两次关闭 | R005 | R005-A01, R005-A02 | NOT_READY · T1 需获准真机账号及已下载的测试附件。 |
| [文件打开与分享扩展分流](cases/entry/case_006_file_handoff.md) · 需求 1、4 | iOS/iPadOS 17+·本地测试用户 · 端到端 | 集成 · 文件 App → 打开方式或分享面板 → 主应用或扩展 | R006 | R006-A01, R006-A02 | READY |
| [加载阶段取消与重新打开](cases/entry/case_007_cancel_read.md) · 需求 7 | iOS 17+ 隔离调试设备·授权调试员 · 端到端 | 边界 · 文件打开 → 读取中 → 关闭 → 再次打开 | R007 | R007-A01, R007-A02 | NOT_READY · T3 须提供受控文件提供方或仅暂停目标读取的调试方法，确认可恢复且不阻塞主线程。 |
| [同名文件切换](cases/entry/case_008_same_filename.md) · 需求 1、4、7 | iOS/iPadOS 17+·本地测试用户 · 端到端 | 边界 · 主应用打开 A → 再接收同名 B → 关闭 | R008 | R008-A01, R008-A02 | READY |
| [支持的后缀与中文文件名](cases/attachments/case_009_extensions.md) · 需求 17 | iOS/iPadOS 17+·本地测试用户 · 端到端 | 边界 · 文件提供方 → 类型识别 → 读取 → 预览 | R009 | R009-A01, R009-A02 | READY |
| [空文件提示和恢复](cases/attachments/case_010_empty_file.md) · 需求 3 | iOS 17+ 隔离调试设备·授权调试员 · 端到端 | 异常恢复 · 空附件 → 读取检查 → 错误页 → 有效附件 | R010 | R010-A01, R010-A02 | READY |
| [文件在读取前失效](cases/attachments/case_011_missing_file.md) · 需求 3 | iOS 17+ 隔离调试设备·授权调试员 · 端到端 | 异常恢复 · 已选附件 → 文件不再可读 → 错误处理 → 重试 | R011 | R011-A01, R011-A02 | NOT_READY · T3 须提供受控文件提供方或仅暂停目标读取的调试方法，确认可恢复且不阻塞主线程。 |
| [ZIP 与文件夹的入口筛选](cases/attachments/case_012_unsupported_input.md) · 需求 17 | iOS/iPadOS 17+·本地测试用户 · 端到端 | 异常恢复 · 「文件」单选 → iOS 分享面板按声明类型筛选 → 比对 HTML Reviewer 可用性。应用内格式提示另见 R051。 | R012 | R012-A01, R012-A02 | READY |
| [多附件分享入口筛选](cases/attachments/case_013_multiple_items.md) · 需求 17 | iOS/iPadOS 17+·本地测试用户 · 端到端 | 异常恢复 · 「文件」 → 系统分享面板 → 按 Share/Info.plist 中 NSExtensionActivationRule 过滤。扩展内部数量校验单列 R050。 | R013 | R013-A01, R013-A02, R013-A03 | READY |
| [缺失本地资源及相邻文件隔离](cases/attachments/case_014_missing_assets.md) · 需求 18 | iOS/iPadOS 17+·本地测试用户 · 独立功能 | 异常恢复 · 单文件 → 相对路径加载失败 → 提示 → 继续阅读 | R014 | R014-A01, R014-A02 | READY |
| [原件完整与正常关闭清理](cases/session/case_015_close_cleanup.md) · 需求 4、7 | iOS 17+ 隔离调试设备·授权调试员 · 端到端 | 状态与隔离 · 主应用和扩展各自预览 → 改筛选 → 关闭 → 检查临时目录 | R015 | R015-A01, R015-A02, R015-A03 | READY |
| [后台切换保留会话](cases/session/case_016_background_resume.md) · 需求 7、10 | iOS 17+ 隔离调试设备·授权调试员 · 端到端 | 状态与隔离 · 报告筛选 → 页内跳转 → 切到其他应用 → 返回 | R016 | R016-A01, R016-A02 | READY |
| [意外退出后清理](cases/session/case_017_interrupted_exit.md) · 需求 7 | iOS 17+ 隔离调试设备·授权调试员 · 端到端 | 异常恢复 · 预览中止进程 → 同一入口重启 → 检查残留 | R017 | R017-A01, R017-A02, R017-A03 | READY |
| [网页会话隔离](cases/session/case_018_web_storage.md) · 需求 4、7 | iOS/iPadOS 17+·本地测试用户 · 端到端 | 边界 · 同一报告 → 输入和筛选 → 关闭 → 再开 | R018 | R018-A01, R018-A02 | READY |
| [离线图文与表格](cases/rendering/case_019_offline_content.md) · 需求 2 | iOS/iPadOS 17+·本地测试用户 · 独立功能 | 正常流程 · 本地文件 → 离线加载 → 首屏至文末 | R019 | R019-A01, R019-A02 | READY |
| [离线交互图表筛选](cases/rendering/case_020_chart_filter.md) · 需求 5 | iOS/iPadOS 17+·本地测试用户 · 独立功能 | 正常流程 · 脚本执行 → 选择季度 → 点数据柱 → 恢复全年 | R020 | R020-A01 | READY |
| [演示文稿翻页](cases/rendering/case_021_slides.md) · 需求 6 | iOS/iPadOS 17+·本地测试用户 · 独立功能 | 正常流程 · 网页翻页按钮 → 文稿内部状态 → 上一页 | R021 | R021-A01, R021-A02 | READY |
| [双指缩放和水平平移](cases/rendering/case_022_pinch_zoom.md) · 需求 2、19 | iOS/iPadOS 17+·本地测试用户 · 独立功能 | 边界 · 图文 → 双指放大 → 左右拖动 → 缩回 | R022 | R022-A01, R022-A02 | READY |
| [工具栏自动收起和恢复](cases/reader/case_023_scroll_bars.md) · 需求 8 | iOS/iPadOS 17+·本地测试用户 · 独立功能 | 正常流程 · 长文 → 微小拖动 → 向下阅读 → 向上回看 | R023 | R023-A01, R023-A02 | READY |
| [内部手势不误收栏](cases/reader/case_024_nested_gestures.md) · 需求 8 | iOS/iPadOS 17+·本地测试用户 · 独立功能 | 边界 · 嵌套滚动区或滑块 → 手势 → 主页面滚动 | R024 | R024-A01, R024-A02 | READY |
| [手动全屏与按钮对齐](cases/reader/case_025_fullscreen_alignment.md) · 需求 9、21 | iOS/iPadOS 17+·本地测试用户 · 独立功能 | 正常流程 · 报告顶部 → 全屏 → 滚动缩放 → 退出 | R025 | R025-A01, R025-A02 | READY |
| [无滚动文稿退出全屏](cases/reader/case_026_slide_fullscreen.md) · 需求 6、9 | iOS/iPadOS 17+·本地测试用户 · 独立功能 | 边界 · 文稿第一页 → 全屏 → 第三页 → 退出 | R026 | R026-A01 | READY |
| [锚点后退与前进](cases/reader/case_027_anchor_history.md) · 需求 10 | iOS/iPadOS 17+·本地测试用户 · 独立功能 | 正常流程 · 页内目录 → 年度路线 → 后退 → 前进 | R027 | R027-A01, R027-A02, R027-A03 | READY |
| [刷新恢复初始状态](cases/reader/case_028_reload.md) · 需求 11 | iOS/iPadOS 17+·本地测试用户 · 独立功能 | 正常流程 · 本地报告筛选 → 手动刷新 → 重新渲染 | R028 | R028-A01, R028-A02 | READY |
| [正文搜索与结果导航](cases/reader/case_029_find_text.md) · 需求 12 | iOS/iPadOS 17+·本地测试用户 · 独立功能 | 正常流程 · 搜索按钮 → 输入关键词 → 下一处与上一处 → 完成 | R029 | R029-A01, R029-A02 | READY |
| [搜索零结果和重新输入](cases/reader/case_030_find_empty.md) · 需求 12 | iOS/iPadOS 17+·本地测试用户 · 独立功能 | 边界 · 命中结果 → 修改为无结果 → 清空 → 再搜索 | R030 | R030-A01, R030-A02 | READY |
| [取消分享保留现场](cases/sharing/case_031_cancel_share.md) · 需求 13 | iOS/iPadOS 17+·本地测试用户 · 端到端 | 状态与隔离 · 修改筛选 → 分享面板 → 取消 → 返回预览 | R031 | R031-A01 | READY |
| [分享原件字节一致](cases/sharing/case_032_export_original.md) · 需求 4、13 | iOS/iPadOS 17+·本地测试用户 · 端到端 | 状态与隔离 · 报告 → 分享 → 存储到文件 → 独立目录比对 | R032 | R032-A01, R032-A02 | READY |
| [分享扩展接收与返回](cases/sharing/case_033_share_roundtrip.md) · 需求 1、13 | iOS/iPadOS 17+·本地测试用户 · 端到端 | 集成 · 主应用 → 系统分享 → HTML Reviewer 扩展 → 关闭 | R033 | R033-A01, R033-A02 | READY |
| [默认加载在线图表](cases/network/case_034_online_chart.md) · 需求 14 | iOS 17+·受控站点测试用户 · 端到端 | 集成 · 附件 → 请求 HTTPS 图表脚本 → 渲染与筛选 | R034 | R034-A01, R034-A02 | NOT_READY · T2 须提供独占测试站点、批次对账与可独立恢复的配置。未具备前不请求站点。 |
| [断网降级和恢复刷新](cases/network/case_035_offline_retry.md) · 需求 15 | iOS 17+·受控站点测试用户 · 端到端 | 异常恢复 · 首次离线加载 → 忽略提示 → 恢复网络 → 手动刷新 | R035 | R035-A01, R035-A02 | NOT_READY · T2 须提供独占测试站点、批次对账与可独立恢复的配置。未具备前不请求站点。 |
| [单个在线资源失败](cases/network/case_036_broken_image.md) · 需求 15、18 | iOS 17+·受控站点测试用户 · 端到端 | 异常恢复 · 有效脚本和失效图片 → 弱提示 → 继续交互 | R036 | R036-A01, R036-A02 | NOT_READY · T2 须提供独占测试站点、批次对账与可独立恢复的配置。未具备前不请求站点。 |
| [独立外链与返回](cases/network/case_037_external_navigation.md) · 需求 16 | iOS 17+·受控站点测试用户 · 端到端 | 集成 · 全屏报告 → 外链 A → 站内 B → 后退 → 完成 | R037 | R037-A01, R037-A02 | NOT_READY · T2 须提供独占测试站点、批次对账与可独立恢复的配置。未具备前不请求站点。 |
| [外链失败后联网重试](cases/network/case_038_external_failure.md) · 需求 16 | iOS 17+·受控站点测试用户 · 端到端 | 异常恢复 · 点普通 HTTPS 链接 → 独立 Safari 窗口失败 → 原窗口恢复联网重试 → 完成。直接关闭另见 R052。 | R038 | R038-A01, R038-A02 | NOT_READY · T2 须提供独占测试站点、批次对账与可独立恢复的配置。未具备前不请求站点。 |
| [手机长文件名与屏幕安全区](cases/layout/case_039_phone_layout.md) · 需求 19 | iPhone iOS 17+·阅读用户 · 独立功能 | 边界 · 窄屏手机 → 长文件名 → 横竖屏浏览 | R039 | R039-A01, R039-A02 | READY |
| [iPad 宽屏与旋转](cases/layout/case_040_ipad_layout.md) · 需求 19、21 | iPadOS 17+·阅读用户 · 独立功能 | 兼容 · iPad → 横竖切换 → 页面重排 → 分享 | R040 | R040-A01, R040-A02 | READY |
| [系统外观与网页配色](cases/layout/case_041_appearance.md) · 需求 20 | iOS/iPadOS 17+·本地测试用户 · 独立功能 | 兼容 · 浅色 → 深色 → 浅色 → 报告和搜索栏 | R041 | R041-A01, R041-A02, R041-A03 | READY |
| [全屏旋转不重载](cases/layout/case_042_rotation.md) · 需求 21 | iOS/iPadOS 17+·本地测试用户 · 独立功能 | 兼容 · 手机或 iPad → 选季度 → 全屏 → 横屏 → 竖屏 | R042 | R042-A01, R042-A02 | READY |
| [Duo 完全展开与方向切换](cases/layout/case_043_duo_rotation.md) · 需求 19、21 | Duo 模拟器 iOS 27.2·设备操作员 · 独立功能 | 兼容 · Device Hub → Open → 内屏横向 → Rotate Right → 内屏纵向 | R043 | R043-A01 | READY |
| [Duo 全屏折叠再展开](cases/layout/case_044_duo_fold.md) · 需求 9、10、21 | Duo 模拟器 iOS 27.2·设备操作员 · 端到端 | 状态与隔离 · 内屏全屏 → Closed 外屏 → Open 内屏 → 退出全屏 → 后退 | R044 | R044-A01, R044-A02 | READY |
| [Duo 外屏起步与半展开](cases/layout/case_045_duo_partial.md) · 需求 19、21 | Duo 模拟器 iOS 27.2·设备操作员 · 端到端 | 边界 · Closed → Partially Open → Open → Closed | R045 | R045-A01, R045-A02 | READY |
| [网页进程中断与恢复](cases/recovery/case_046_web_content_exit.md) · 需求 11 | iOS 17+ 隔离调试设备·授权调试员 · 独立功能 | 异常恢复 · 页面加载完成 → WebKit 内容进程终止 → 提示 → 刷新 | R046 | R046-A01, R046-A02 | NOT_READY · T4 须能唯一辨认本轮 WebContent 子进程并安全解除故障。 |
| [分享提供方未交付附件](cases/sharing/case_047_provider_failure.md) · 需求 3 | iOS 17+ 隔离调试设备·授权调试员 · 端到端 | 异常恢复 · 分享面板 → PreviewShare → 提供方返回空 URL → 关闭重试 | R047 | R047-A01, R047-A02 | NOT_READY · T5 须有能实际交付 public.html 且在回调中返回空 URL 的测试来源。 |
| [关闭后从微信重分享原件](cases/session/case_048_wechat_reopen.md) · 需求 4、7 | iOS 17+ 真机·微信测试用户 · 端到端 | 集成 · 微信同一附件 → 分享扩展 → 改筛选并关闭 → 再次分享 | R048 | R048-A01, R048-A02 | NOT_READY · T1 需获准真机账号及已下载的测试附件。 |
| [加载期间禁止重复刷新](cases/reader/case_049_reload_while_loading.md) · 需求 11 | iOS 17+·受控站点测试用户 · 端到端 | 边界 · 在线图表 → 刷新 → 脚本延迟期间再次点按 → 响应完成 | R049 | R049-A01, R049-A02 | NOT_READY · T2 须提供独占测试站点、批次对账与可独立恢复的配置。未具备前不请求站点。 |
| [扩展收到多附件时拒绝](cases/sharing/case_050_delivered_multiple.md) · 需求 17 | iOS 17+ 隔离调试设备·授权调试员 · 端到端 | 异常拦截 · 测试来源 → 系统分享 → PreviewShare.viewDidLoad → 展平 attachments → providers.count 不等于 1 → format → 关闭返回。系统未交付时本案阻塞，不能用 R013 的过滤结果替代。 | R050 | R050-A01 | NOT_READY · T6 须有经过授权且能经系统入口实际送达负例的测试来源，能观察接收分支及撤销配置。普通分享菜单可能在交付前过滤。 |
| [应用收到不支持的格式](cases/attachments/case_051_delivered_format.md) · 需求 17 | iOS 17+ 隔离调试设备·授权调试员 · 端到端 | 异常拦截 · 文件来源 → 系统交付文件 URL → Landing.open → Attachment.read → 后缀或常规文件校验 → format → PreviewRoot 错误页。与 R012 入口过滤独立。 | R051 | R051-A01 | NOT_READY · T6 须有经过授权且能经系统入口实际送达负例的测试来源，能观察接收分支及撤销配置。普通分享菜单可能在交付前过滤。 |
| [外链失败后直接关闭](cases/network/case_052_dismiss_failed_link.md) · 需求 16 | iOS 17+·受控站点测试用户 · 端到端 | 异常返回 · Links.html → linkActivated → Browser.link → SFSafariViewController → 失败页点完成 → 返回 Reader。只验证直接退出，恢复网络重试由 R038 验证。 | R052 | R052-A01 | NOT_READY · T2 须提供独占测试站点、批次对账与可独立恢复的配置。未具备前不请求站点。 |
| [新附件抢先完成时忽略旧结果](cases/entry/case_053_superseded_read.md) · 需求 1、7 | iOS 17+ 隔离调试设备·授权调试员 · 端到端 | 并发替换 · 同一 Landing 在读取 A 时收到 B → open 自动取消旧 work → B 先写入 result → A 异步返回时 Task.isCancelled → 丢弃旧副本。R007 验证的是手动取消。 | R053 | R053-A01 | NOT_READY · T3 须提供受控文件提供方或仅暂停目标读取的调试方法，确认可恢复且不阻塞主线程。 |
| 账号审批、重审及服务端幂等 | 当前本地版本 | 无审批、消息队列或服务写入入口 | 无 | 无 | 不适用。重复操作按 R049 和 R053 的应用状态核对 |
| 文件提供方单独撤销授权 | 外部存储来源 | 已获访问权后撤回 | 无 | 无 | TODO 缺少可重复撤权的提供方及独立判据。R011 的文件失效不能证明撤权 |

## 需求覆盖对照

按[首轮验收场景](../需求文档.md)的序号列出相关用例。关联仅说明覆盖关系，执行以正文的验收规则为准。

1. [R002 微信附件冷启动](cases/entry/case_002_wechat_cold.md)、[R003 微信附件热启动](cases/entry/case_003_wechat_warm.md)、[R004 邮件附件首次打开](cases/entry/case_004_mail_first.md)、[R005 邮件中连续打开不同附件](cases/entry/case_005_mail_sequence.md)、[R006 文件打开与分享扩展分流](cases/entry/case_006_file_handoff.md)、[R008 同名文件切换](cases/entry/case_008_same_filename.md)、[R033 分享扩展接收与返回](cases/sharing/case_033_share_roundtrip.md)、[R053 新附件抢先完成时忽略旧结果](cases/entry/case_053_superseded_read.md)
2. [R019 离线图文与表格](cases/rendering/case_019_offline_content.md)、[R022 双指缩放和水平平移](cases/rendering/case_022_pinch_zoom.md)
3. [R010 空文件提示和恢复](cases/attachments/case_010_empty_file.md)、[R011 文件在读取前失效](cases/attachments/case_011_missing_file.md)、[R047 分享提供方未交付附件](cases/sharing/case_047_provider_failure.md)
4. [R004 邮件附件首次打开](cases/entry/case_004_mail_first.md)、[R006 文件打开与分享扩展分流](cases/entry/case_006_file_handoff.md)、[R008 同名文件切换](cases/entry/case_008_same_filename.md)、[R015 原件完整与正常关闭清理](cases/session/case_015_close_cleanup.md)、[R018 网页会话隔离](cases/session/case_018_web_storage.md)、[R032 分享原件字节一致](cases/sharing/case_032_export_original.md)、[R048 关闭后从微信重分享原件](cases/session/case_048_wechat_reopen.md)
5. [R020 离线交互图表筛选](cases/rendering/case_020_chart_filter.md)
6. [R021 演示文稿翻页](cases/rendering/case_021_slides.md)、[R026 无滚动文稿退出全屏](cases/reader/case_026_slide_fullscreen.md)
7. [R001 直接启动与首次使用](cases/entry/case_001_first_launch.md)、[R003 微信附件热启动](cases/entry/case_003_wechat_warm.md)、[R007 加载阶段取消与重新打开](cases/entry/case_007_cancel_read.md)、[R008 同名文件切换](cases/entry/case_008_same_filename.md)、[R015 原件完整与正常关闭清理](cases/session/case_015_close_cleanup.md)、[R016 后台切换保留会话](cases/session/case_016_background_resume.md)、[R017 意外退出后清理](cases/session/case_017_interrupted_exit.md)、[R018 网页会话隔离](cases/session/case_018_web_storage.md)、[R048 关闭后从微信重分享原件](cases/session/case_048_wechat_reopen.md)、[R053 新附件抢先完成时忽略旧结果](cases/entry/case_053_superseded_read.md)
8. [R023 工具栏自动收起和恢复](cases/reader/case_023_scroll_bars.md)、[R024 内部手势不误收栏](cases/reader/case_024_nested_gestures.md)
9. [R025 手动全屏与按钮对齐](cases/reader/case_025_fullscreen_alignment.md)、[R026 无滚动文稿退出全屏](cases/reader/case_026_slide_fullscreen.md)、[R044 Duo 全屏折叠再展开](cases/layout/case_044_duo_fold.md)
10. [R016 后台切换保留会话](cases/session/case_016_background_resume.md)、[R027 锚点后退与前进](cases/reader/case_027_anchor_history.md)、[R044 Duo 全屏折叠再展开](cases/layout/case_044_duo_fold.md)
11. [R028 刷新恢复初始状态](cases/reader/case_028_reload.md)、[R046 网页进程中断与恢复](cases/recovery/case_046_web_content_exit.md)、[R049 加载期间禁止重复刷新](cases/reader/case_049_reload_while_loading.md)
12. [R029 正文搜索与结果导航](cases/reader/case_029_find_text.md)、[R030 搜索零结果和重新输入](cases/reader/case_030_find_empty.md)
13. [R031 取消分享保留现场](cases/sharing/case_031_cancel_share.md)、[R032 分享原件字节一致](cases/sharing/case_032_export_original.md)、[R033 分享扩展接收与返回](cases/sharing/case_033_share_roundtrip.md)
14. [R034 默认加载在线图表](cases/network/case_034_online_chart.md)
15. [R035 断网降级和恢复刷新](cases/network/case_035_offline_retry.md)、[R036 单个在线资源失败](cases/network/case_036_broken_image.md)
16. [R037 独立外链与返回](cases/network/case_037_external_navigation.md)、[R038 外链失败后联网重试](cases/network/case_038_external_failure.md)、[R052 外链失败后直接关闭](cases/network/case_052_dismiss_failed_link.md)
17. [R009 支持的后缀与中文文件名](cases/attachments/case_009_extensions.md)、[R012 ZIP 与文件夹的入口筛选](cases/attachments/case_012_unsupported_input.md)、[R013 多附件分享入口筛选](cases/attachments/case_013_multiple_items.md)、[R050 扩展收到多附件时拒绝](cases/sharing/case_050_delivered_multiple.md)、[R051 应用收到不支持的格式](cases/attachments/case_051_delivered_format.md)
18. [R014 缺失本地资源及相邻文件隔离](cases/attachments/case_014_missing_assets.md)、[R036 单个在线资源失败](cases/network/case_036_broken_image.md)
19. [R022 双指缩放和水平平移](cases/rendering/case_022_pinch_zoom.md)、[R039 手机长文件名与屏幕安全区](cases/layout/case_039_phone_layout.md)、[R040 iPad 宽屏与旋转](cases/layout/case_040_ipad_layout.md)、[R043 Duo 完全展开与方向切换](cases/layout/case_043_duo_rotation.md)、[R045 Duo 外屏起步与半展开](cases/layout/case_045_duo_partial.md)
20. [R041 系统外观与网页配色](cases/layout/case_041_appearance.md)
21. [R025 手动全屏与按钮对齐](cases/reader/case_025_fullscreen_alignment.md)、[R040 iPad 宽屏与旋转](cases/layout/case_040_ipad_layout.md)、[R042 全屏旋转不重载](cases/layout/case_042_rotation.md)、[R043 Duo 完全展开与方向切换](cases/layout/case_043_duo_rotation.md)、[R044 Duo 全屏折叠再展开](cases/layout/case_044_duo_fold.md)、[R045 Duo 外屏起步与半展开](cases/layout/case_045_duo_partial.md)
