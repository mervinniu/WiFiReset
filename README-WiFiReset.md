# CarHotspot 改造版：车机蓝牙连接时重置 Wi-Fi

## 目标行为

- 车机蓝牙从“未连接”变为“已连接”时：
  1. 关闭手机 Wi-Fi；
  2. 等待 2 秒；
  3. 自动打开手机 Wi-Fi。
- 车机蓝牙断开时：**不做任何操作**。
- 只响应车机蓝牙连接状态，不响应热点开关、不响应断开。

## 实现说明

iOS 不允许普通 App 直接调用系统开关 Wi-Fi。因此本 App 仍然沿用原项目的
`shortcuts://run-shortcut?name=...` 方案：

- App 负责监听车机蓝牙连接/断开状态；
- 检测到“连接”边沿时，触发一条名为 **车机WiFi重置** 的快捷指令；
- 该快捷指令负责执行：

  1. `设定 Wi-Fi` → 关闭
  2. `等待` → 2 秒
  3. `设定 Wi-Fi` → 打开

- 检测到“断开”边沿时只更新界面状态文字，不触发任何快捷指令。

把 2 秒等待放在快捷指令里而不是 App 的定时器里，是为了避免
`UIApplication.shared.open` 把 App 切到后台后，App 定时器被 iOS 挂起导致
“Wi-Fi 不会再打开”。

## 快捷指令创建步骤（iOS 16）

1. 打开「快捷指令」App → 新建快捷指令，命名为 **车机WiFi重置**。
2. 添加动作「设定 Wi-Fi」→ 设为「关闭」。
3. 添加动作「等待」→ 2 秒。
4. 添加动作「设定 Wi-Fi」→ 设为「打开」。
5. 保存。

App 内「Wi-Fi 重置快捷指令」保持默认 `车机WiFi重置` 即可。

## App 设置步骤

1. 安装本改造版 App，允许蓝牙权限。
2. 检测模式：
   - 默认是 **常驻(音频保活)**，通过蓝牙 HFP/A2DP 音频路由检测车机蓝牙连接；
   - 在「车机蓝牙名称」填写车机蓝牙名称的一部分（例如 `Mazda`），避免 AirPods 等其它蓝牙设备误触发；
   - 如果使用 **省电(BLE唤醒)**，先扫描并绑定车机 BLE，此时按 BLE 连接判断。
3. 打开「后台监控车机蓝牙」，建议保持 App 后台常驻（音频保活模式会播放无声 WAV）。
4. 先用 App 里的「测试执行」按钮测试快捷指令是否能关闭并重新打开 Wi-Fi。
5. 上车连接车机蓝牙，观察 App 状态变为“车机已连 -> 重置 Wi-Fi（关 2 秒再开）”；断开后状态变为“车机已断（不操作）”。

## 与原版源码的改动

- `Sources/HotspotMonitor.swift`
  - 原来的 `onShortcutName` / `offShortcutName` 改为单一 `wifiResetShortcutName`，默认 `车机WiFi重置`；
  - 默认检测模式改为 `.audio`（常驻音频保活）；
  - `applyState(connected:)`：只在 `connected == true` 时触发重置快捷指令；断开只更新状态，不执行任何快捷指令；
  - `testRun()` 改为执行一次 Wi-Fi 重置快捷指令。
- `Sources/ContentView.swift`
  - 移除开/关热点两个输入框，改为一个「Wi-Fi 重置快捷指令」输入框；
  - 增加「车机蓝牙名称」输入框，对应 `targetDeviceName`，避免其它蓝牙设备误触发；
  - 界面文字改为 Wi-Fi 重置说明；
  - App 显示名改为「WiFiReset」。
- `project.yml` / `Sources/Info.plist`
  - 显示名更新；
  - 保留蓝牙权限说明、后台音频/蓝牙模式、App 图标键。
- `Sources/AppIcon*.png`
  - 已加入新图标资源。

## 兼容性说明

- 最低系统：iOS 16.0；仅 arm64（与原工程一致）。
- 本环境是 Windows，没有 Xcode/iOS SDK，无法在本地编译 IPA。请把本目录推送到
  GitHub 后使用仓库自带的 GitHub Actions（macOS Runner）编译，或使用 macOS/Xcode 编译。
- 原已修复的 `CarHotspot-fixed.ipa` 不包含本逻辑改造，只包含 Info.plist 修复和图标；
  若要使用新逻辑，需要用本改造源码重新构建。

## 不重新编译的临时用法（使用已有 CarHotspot-fixed.ipa）

如果暂时不想重新编译新源码，已经安装的修复版 IPA 也能通过配置接近目标行为：

1. 在「快捷指令」创建一条名为 **车机WiFi重置** 的快捷指令：
   - 设定 Wi-Fi：关闭
   - 等待：2 秒
   - 设定 Wi-Fi：打开
2. 打开旧版 App：
   - 「开启热点快捷指令」填 `车机WiFi重置`；
   - 「关闭热点快捷指令」清空（删除所有文字）；
   - 「检测模式」选「常驻(音频保活)」；或选「省电(BLE唤醒)」并先绑定车机 BLE。
3. 旧版音频模式没有「车机蓝牙名称」输入框，所以任何蓝牙音频设备连接都可能触发；
   如果只用车机蓝牙，或改用 BLE 绑定车机，则影响较小。新版源码已补上这个输入框。

## 应用名称

- Home Screen 显示名：`WiFiReset`
- `CFBundleName`：`WiFiReset`
- `CFBundleDisplayName`：`WiFiReset`
- 可执行文件仍叫 `CarHotspot`（内部名称，不影响桌面显示）

## 安装后如果“iPhone 存储空间”看不到 App

这不是 IPA 的 Info.plist 问题，而是 TrollStore 默认把应用注册为系统应用；系统注册的 TrollStore 应用通常不会出现在「设置 → 通用 → iPhone 存储空间」。

处理方法：

1. 打开 TrollStore → Apps（应用）列表，找到 `WiFiReset`。
2. 点击它，选择 **Switch to User / 切换到用户**（有的版本在长按或详情菜单里）。
3. 如果列表或图标没有立刻刷新：TrollStore → Settings → **Refresh App Registrations / 刷新应用注册**，必要时再点 **Rebuild Icon Cache / 重建图标缓存**。
4. 回到 设置 → 通用 → iPhone 存储空间，应能看到 `WiFiReset`。

注意：这是 TrollStore 的注册方式决定的，不能只靠改 Info.plist 强制实现；需要在手机上执行一次“切换到用户”。切换后若无法启动，可在 TrollStore 里切回系统注册，或使用持久性助手刷新注册。
