# FlightLog iOS — 原生 SwiftUI 航班追踪与飞行护照（含实时 API & GitHub Actions 云编译）

参考 Flighty 的核心动效与 iOS 原生交互打造，基于 **SwiftUI + MapKit 3D 地球 + SwiftData + ActivityKit（灵动岛 / 锁屏实时活动）**，并内置 **AirLabs / AeroDataBox 实时航班 API** 与 **GitHub Actions 自动编译工作流**。

---

## 一、如何接入实时航班 API（无需改代码，App 内直接填入）

App 已内置 `FlightAPIService`，支持两个主流实时航班数据源，打开 App 点击右上角 **齿轮图标（设置）** 即可配置：

1. **AirLabs（推荐，免信用卡免费注册）**：
   - 前往 `https://airlabs.co/signup` 注册免费账号，复制 Dashboard 中的 `API Key`。
   - 在 App 设置中选择 `AirLabs` 并粘贴 Key。
   - 支持按航班号实时查询：起降机场、计划/预计时间、航站楼、登机口、延误分钟、机型，以及**飞机实时 GPS 经纬度、航向角、高度与巡航速度**（会在 3D 地球上直接显示实时飞机图标）。
2. **AeroDataBox（RapidAPI，免费套餐每月 600 次）**：
   - 在 RapidAPI 订阅 AeroDataBox BASIC（免费）套餐，复制 `X-RapidAPI-Key`。
   - 在 App 设置中切换为 `AeroDataBox` 并粘贴 Key，支持按航班号 + 日期查询历史与未来航班。

配置完成后：
- 在「添加航班」中输入航班号（如 `SQ634`），点击 **「实时查询并自动填充」** 即可一键拉取全部信息。
- 在任意航班详情页点击 **「同步实时动态」**，会立即刷新登机口、延误与实时位置，并同步更新灵动岛。

---

## 二、能否在 GitHub 上编译与签名？完整方案说明

**可以！** 本压缩包已内置 `.github/workflows/build-ios.yml`，只要把解压后的整个文件夹推送到你的 GitHub 仓库（公开或私有均可），GitHub Actions 会自动在 `macos-15` 云端 Mac 上用 XcodeGen 生成工程并编译出 `.ipa`。

根据你是否有 **\$99/年 Apple Developer 付费账号**，分为两种签名方式：

### 方案 A：无付费开发者账号（免费 Apple ID，最省钱）
> 免费 Apple ID 无法在 GitHub 云端直接生成长期签名，但可以在 GitHub 云端编译出未签名 `.ipa`，再用手机/电脑免费自签安装。

1. 将本项目推送到 GitHub，进入仓库 **Actions** 页面，运行 **Build FlightLog iOS** 工作流。
2. 等待约 3–5 分钟，在运行结果的 **Artifacts** 中下载 `FlightLog-Unsigned-IPA`（内含 `FlightLog-Unsigned.ipa`）。
3. 使用以下任一免费工具（登录你的免费 Apple ID）签名并装到 iPhone：
   - **SideStore**（推荐，首次用电脑装好后，以后在 iPhone 上直接点一下就能续签，无需电脑）
   - **AltStore** 或 **Sideloadly**（Windows / Mac 均可）
   - *注：免费账号自签每 7 天需续签一次（SideStore 可在手机端自动/一键续签），且不支持开启 Widget/灵动岛的 App Groups 推送时可在 `project.yml` 中临时移除 `FlightLogWidget` 依赖以减少 App ID 占用。*

### 方案 B：有 \$99/年 Apple Developer 付费账号（GitHub 全自动签名）
1. 在 Apple Developer 后台生成 Distribution 证书（导出为 `.p12`）和 Ad-Hoc / App Store 描述文件（`.mobileprovision`）。
2. 将它们转成 Base64，添加到 GitHub 仓库的 **Settings → Secrets and variables → Actions**：
   - `BUILD_CERTIFICATE_BASE64`：`.p12` 文件的 Base64
   - `P12_PASSWORD`：导出 `.p12` 时设置的密码
   - `BUILD_PROVISION_PROFILE_BASE64`：主 App `.mobileprovision` 的 Base64
   - `WIDGET_PROVISION_PROFILE_BASE64`：（可选）Widget `.mobileprovision` 的 Base64
   - `APPLE_TEAM_ID`：你的 10 位 Apple Team ID
3. 在 Actions 中手动触发工作流并将 `signed_build` 选为 `true`，工作流会自动导入证书、签名并导出可直接安装的 `FlightLog-Signed.ipa`。

---

## 三、本地 Mac + Xcode 运行（可选）
```bash
brew install xcodegen
xcodegen generate
open FlightLog.xcodeproj
```
在 Xcode 中为 `FlightLogApp` 和 `FlightLogWidget` 选择你的 Team 并修改 Bundle Identifier，连接 iPhone 按 `⌘R` 即可。
