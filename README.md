# HTML Reviewer

用于临时浏览单个 HTML 附件的 iPhone 和 iPad 应用，最低支持 iOS 17。直接启动显示分享指引，在其他应用中选择「HTML Reviewer」可以打开文件。分享扩展在来源应用内展示预览，关闭后返回来源应用。

## 运行

用 Xcode 打开 HTMLReviewer.xcodeproj，选择 HTMLReviewer 和 iOS 模拟器，按 ⌘R。真机安装前需为应用和 PreviewShare 扩展设置签名团队。项目没有第三方运行依赖。

在模拟器 Debug 模式下，可在 Scheme 的 Run → Arguments → Environment Variables 中设置 REVIEW_SAMPLE 为 Sample.html，启动后直接打开示例报告。删除变量后恢复首页。用 ⌘U 运行界面测试。

如需变更工程结构，编辑 project.yml 后运行 xcodegen generate。已有工程可以直接编译。若本机默认开发工具指向 CommandLineTools，可在当前终端会话执行以下命令。

```sh
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
xcrun simctl list devices available
xcodebuild -scheme HTMLReviewer -destination 'platform=iOS Simulator,name=iPhone Duo' -parallel-testing-enabled NO test
swiftc Shared/Attachment.swift Tests/FileChecks.swift -o /tmp/hrFileChecks && /tmp/hrFileChecks
swift Tests/ShareActivationChecks.swift
```

## 数据和兼容性

- 两个入口使用各自的临时目录。应用只把所选附件交给网页视图读取，不导入同目录中的文件。预览使用非持久化网页数据存储。
- JavaScript 和在线资源默认开启，建议只打开可信来源的附件。外部网页使用独立的 Safari 浏览窗口，系统网络策略仍然适用。
- 主应用识别 public.html 文档，分享扩展接收单个 public.html 附件。来源应用若只分享一段文字或网址，请先将原附件保存到「文件」再分享。
- [需求与验收场景](docs/需求文档.md)
