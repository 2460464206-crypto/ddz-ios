# iOS 客户端 · 云端 Mac 编译说明

## 目录

- `DDZ.swiftpm/` — Swift Playgrounds 格式的 iOS 工程（SwiftUI）
- `.github/workflows/build-ios.yml` — GitHub Actions 云端 Mac 构建脚本

## 用 GitHub Actions 云端 Mac 编译（推荐）

1. 注册 GitHub 账号（免费）：https://github.com/signup
2. 新建一个 **私有仓库**（Private，避免源码公开）。
3. 上传本目录两个内容：`DDZ.swiftpm/` 文件夹和 `.github/` 文件夹（保持目录结构）。
   - 网页端：仓库页面点 "Add file → Upload files"，把两个文件夹拖进去，点 Commit。
4. 仓库页顶部 "Actions" 标签 → 左侧选 "Build iOS App (cloud Mac)" → 右侧 "Run workflow" → 等待约 3–5 分钟变绿。
5. 点进该次运行，页面底部 "Artifacts" 下载 **DDZ-iOS-unsigned**，得到未签名 IPA。

## 装到 iPhone（Windows 上签名，无需付费开发者账号）

1. 下载 Sideloadly：https://sideloadly.io （Windows 版）
2. 手机连电脑，Sideloadly 里拖入 IPA，填自己的 Apple ID，点 Start。
   - 同一 Apple ID 免费证书 7 天有效，过期重新签一次即可。
   - 手机上需在 设置→通用→VPN与设备管理 里信任该证书。
3. 想长期用：Apple Developer Program（688 元/年）+ TestFlight 分发，可装 90 天、可给其他人用。

## 构建失败排查

- Actions 里点开失败步骤看日志；`xcodebuild` 输出在 "Build (unsigned)" 步骤。
- 常见原因：Xcode 版本差异导致的 Swift 编译报错（把报错行修一下即可）。

## 限制（iOS 首版）

- 不含跨应用浮窗、自动读牌、支付通知读取（iOS 系统不允许）。
- 未实现购买流程：会员仍由管理员在后台人工开通后，App 内查询生效状态。
