# 镜识 AI — Ray-Ban Meta 眼镜拍照识别

一个运行在 iPhone 上的 iOS App，通过 Meta 官方 **Wearables Device Access Toolkit (DAT)** 连接 Ray-Ban Meta 智能眼镜（Gen 1 / Gen 2），读取眼镜摄像头画面、拍照，再交给国内的视觉大模型识别，并把结果通过眼镜扬声器朗读出来。

## 关键结论（先读这段）

1. **这件事可以做**：Meta 在 2025 年推出了官方 DAT SDK，2026 年 9 月发布 1.0 稳定版，当前最新版本为 1.1.0。它明确允许第三方 App 读取眼镜摄像头、拍照、放音。Ray-Ban Meta Gen 1/2 都在支持列表内。App 跑在手机上，眼镜负责采集和播放。
2. **默认接入豆包**：本 App 默认使用**火山方舟的豆包 Doubao-Seed-2.1-lite**（OpenAI 兼容接口，支持图片理解），另内置混元 Hy4、通义千问 VL、智谱 GLM-4V、Kimi 视觉等预设。
3. **为什么不用快捷指令做实时识别**：Meta AI App 的「自动导入媒体」只在眼镜**合上镜腿或放入充电盒**时触发，戴着眼镜拍照不会立刻进相册，所以基于「照片」触发器的快捷指令做不到拍完马上分析。本 App 通过 DAT SDK 直连眼镜取流，绕开相册导入，可以做到实时。
4. **WorkBuddy 没有公开 API**：WorkBuddy 桌面端是 AI Agent 工作台，没有对外开放的第三方调用接口。如果你有自建的 OpenAI 兼容转发服务，可以用「WorkBuddy 桥接」预设接入。

## 环境要求

- Xcode 26.4 或更高（DAT 1.1.0 要求 Swift 6.3+）
- iOS 17.2 或更高，真实 iPhone（相机流依赖蓝牙 Classic + 本地 Wi-Fi，模拟器无法完整测试）
- Ray-Ban Meta Gen 1 / Gen 2 眼镜，已与 iPhone 配对
- 手机上安装 **Meta AI** App，并开启眼镜的开发者模式：Meta AI → 设置 → 你的眼镜 → 开发者模式
- 一个国内大模型的 API Key

> 本机只有 Command Line Tools（Swift 6.1.2），没有完整 Xcode，因此**未在此环境编译**。已完成的验证：`project.pbxproj` 通过 `plutil -lint`，12 个 Swift 文件全部通过 `swiftc -parse` 语法解析。眼镜按键触发使用了实验性的 `MWDATInputs`，已在工程中配置依赖。

## 快速开始

1. 用 Xcode 打开 `RayVision.xcodeproj`。
2. 选中 `RayVision` target → Signing & Capabilities，选择你自己的 **Team**，按需修改 Bundle Identifier（默认 `com.rayvision.app`）。
   - 如果改了 Bundle ID，请同步修改 `Info.plist` 里 `CFBundleURLTypes` 的 URL Scheme 与 `MWDAT > AppLinkURLScheme`，两者必须一致。
3. 选择你的 iPhone 作为运行目标，Command+R 运行。
4. 在 App 内点「在 Meta AI 中注册本应用」→ 自动跳转到 Meta AI 批准 → 跳回 App。
5. 若提示授权相机，点「授权眼镜相机权限」并在 Meta AI 中选择「始终允许」。
6. 点「连接眼镜」→「开启取景」，画面出现后输入问题（可留空，留空会自动描述画面）。
7. 点「拍照并识别」。识别结果会显示在 App 上，并默认通过眼镜朗读。
8. **实时触发**：在「设置」中保持「按眼镜拍照键直接识别」开启，连接眼镜并开启取景后，短按镜腿拍照键就会自动抓帧 → 调用豆包 → 朗读结果，不用碰手机。首页会显示按键监听状态。

首次打开 SPM 依赖时，Xcode 会从 GitHub 拉取 `https://github.com/facebook/meta-wearables-dat-ios`，版本锁定为 `1.1.0`，需要联网。

## 内置 AI 服务预设

| 预设 | Base URL | 默认模型 |
|---|---|---|
| **豆包 · 火山方舟（默认）** | `https://ark.cn-beijing.volces.com/api/v3` | `doubao-seed-2-1-lite-260915` |
| 腾讯混元 Hy4（TokenHub） | `https://tokenhub.tencentmaas.com/v1` | `hy4` |
| 腾讯混元视觉（旧接口） | `https://api.hunyuan.cloud.tencent.com/v1` | `hunyuan-vision` |
| 阿里通义千问 VL | `https://dashscope.aliyuncs.com/compatible-mode/v1` | `qwen-vl-max-latest` |
| 智谱 GLM-4V | `https://open.bigmodel.cn/api/paas/v4` | `glm-4v-plus` |
| 月之暗面 Kimi 视觉 | `https://api.moonshot.cn/v1` | `moonshot-v1-8k-vision-preview` |
| WorkBuddy 桥接（自建转发） | `http://localhost:8000/v1` | `workbuddy` |
| 自定义 OpenAI 兼容端点 | 自行填写 | 自行填写 |

所有预设都走同一个 `/chat/completions` 协议，图片以 `data:image/jpeg;base64,...` 的 `image_url` 传入。API Key 存在 **Keychain**，不会写入 UserDefaults。

### 接入 WorkBuddy 的现实做法

WorkBuddy 本身不提供 HTTP API。若确实想让眼镜调用它，需要你在电脑或服务器上跑一个转发服务：对外暴露 OpenAI 兼容的 `/chat/completions`（接收 `image_url`），对内调用 WorkBuddy 的能力，然后把地址填进「WorkBuddy 桥接」预设。App 不需要改动。注意 localhost 只在电脑与手机同机或穿透时可访问。

## 已知限制

- **发布限制**：DAT 仍处于开发者预览/受限发布阶段。个人开发和测试可用，但上架 App Store 面向公众仍需 Meta 审核与发布通道。本 App 的相机和 TTS 用了可发布的能力，但**眼镜按键触发用了实验性的 Inputs 能力，不能用于公开发布**，仅适合个人开发和测试。
- **按键触发需要额外启用**：Inputs 能力必须在 [Wearables Developer Center](https://wearables.developer.meta.com/) 为你的应用启用（开发者模式下可能提示未授权，此时按键监听会显示失败，但手机上的「拍照并识别」按钮仍可用）。没有启用时，请用手机按钮触发，或用 Meta AI App 的手动「导入」后再跑快捷指令。
- **拍照画质**：当前用「视频流中抓帧」的方式拍照，画面是 9:16 裁剪过的，分辨率最高 720×1280。原生 4032×3024 的独立拍照模式在 SDK 里仍是实验性功能，不能发布，所以没有采用。
- **单会话占用**：一副眼镜同一时间只能有一个 DAT 会话。如果 Meta AI 正在用眼镜，先关掉它再打开本 App。合上镜腿会导致会话断开，重新打开后需要重新连接。
- **语音播放**：识别结果用系统 TTS 通过当前蓝牙音频路由播放。眼镜连接后通常走 A2DP；如果同一时间开启麦克风（HFP），音质会降为单声道。建议在安静环境下朗读。
- **网络依赖**：相机流走本地 Wi-Fi，大模型识别走公网，两个都需要可用网络。
- **权限**：开发者模式下 `MetaAppID` 设为 `0`，跳过 attestation。正式发布时需要在 Wearables Developer Center 创建应用，填入 `MetaAppID`、`ClientToken` 和 `TeamID`。

## 项目结构

```
RayVision/
├── RayVision.xcodeproj/project.pbxproj   # 可直接打开的工程
├── generate_xcodeproj.py                 # 工程文件生成脚本（可重复生成）
└── RayVision/
    ├── RayVisionApp.swift                 # 入口、SDK 初始化、URL 回调
    ├── App/AppState.swift                 # 全局状态、注册监听、识别编排
    ├── Glasses/GlassesController.swift    # DAT 会话、相机流、抓拍
    ├── AI/AISettings.swift                # 服务商预设、设置持久化、Keychain
    ├── AI/AIClient.swift                  # OpenAI 兼容视觉请求
    ├── Speech/SpeechOutput.swift          # 眼镜扬声器 TTS
    ├── Storage/HistoryStore.swift         # 本地识别历史
    ├── Models/RecognitionRecord.swift
    └── UI/                                # SwiftUI 页面
```

## 常见问题

- **「在 Meta AI 中注册」点了没反应**：确认 Meta AI 已更新到最新版、眼镜已连接、开发者模式已开启，且 App 的 URL Scheme 与 Info.plist 中的 `AppLinkURLScheme` 完全一致。
- **开启取景失败 / `deviceNotConnected`**：确认 Info.plist 里有 `NSLocalNetworkUsageDescription` 和 `_bonjour._tcp`，工程开启了 Hotspot Configuration capability（已配置在 `RayVision.entitlements`），并且没有其它 App 占用眼镜会话。
- **识别报 401 / 402**：401 通常是 API Key 与站点不匹配；402 通常是模型服务没有在服务商控制台开通。
- **想改 bundle ID**：改 target 的 Bundle Identifier，并同步改 Info.plist 的 URL Scheme 和 `AppLinkURLScheme`。
