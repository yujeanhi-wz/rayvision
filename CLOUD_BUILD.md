# 云端编译 RayVision 并安装到 iPhone

本机（MacBook Pro 2019 Intel / macOS 15.4.1 / 16 GB 可用）无法安装 Xcode 26.4，因此改用**GitHub Actions 免费云端编译 → Sideloadly 免费签名安装**。全程不需要 $99 苹果开发者账号。

## 为什么这样绕

- Xcode 26.4 要求 macOS Tahoe 26.2+，而你的机型（MacBookPro16,3）官方最高只能到 Sequoia 15.x，装不了。
- GitHub Actions 的 `macos-26` runner 自带 Xcode 26.4.1，**公开仓库免费无限分钟**。
- 编译产出**未签名 IPA**，下载到本机后用 Sideloadly + 免费 Apple ID 签名，通过 Wi-Fi 或 USB 装到 iPhone。

## 第一步：把项目推到 GitHub 公开仓库

1. 打开 <https://github.com/new>，创建一个**公开（Public）**仓库，名字随意，例如 `rayvision`。
2. 不要勾选 README / LICENSE / .gitignore（本地已有文件，保持空仓库）。
3. 在本机终端执行（把 `你的用户名` 和 `rayvision` 换成实际的）：

```bash
cd /Users/jacky/WorkBuddy/2026-12-05-10-20-23/RayVision
git init
git add .
git commit -m "RayVision with Doubao and capture button trigger"
git branch -M main
git remote add origin https://github.com/你的用户名/rayvision.git
git push -u origin main
```

> 提醒：API Key 存在 Keychain 和运行时设置里，**不在代码里**，公开仓库不会泄露密钥。

## 第二步：触发云端编译

1. 推送后打开仓库页面 → **Actions** 标签。
2. 左侧选 **Build RayVision IPA** → 右侧点 **Run workflow** → 再点绿色 **Run workflow**。
3. 等待约 5–15 分钟（首次拉取 SPM 依赖会慢一些）。
4. 运行完成后，点进这次运行，在页面底部 **Artifacts** 处下载 `RayVision-unsigned-IPA`（是个 zip）。
5. 解压得到 `RayVision.ipa`。

## 第三步：本机签名并安装

1. 下载 Sideloadly（macOS 10.12+，支持 Intel）：<https://sideloadly.io/> → **Download for macOS**。
2. 打开 Sideloadly，把 `RayVision.ipa` 拖进窗口。
3. 输入你的 **Apple ID**（免费的个人账号即可；建议用应用专用密码，安全性更好）。
4. 用数据线把 iPhone 连到 Mac，或保持同一 Wi-Fi 用无线安装。
5. 在 Sideloadly 里选择你的设备，点 **Start**。
6. iPhone 上首次安装自签应用需要：设置 → 隐私与安全性 → 开发者模式 → 开启并重启。

## 重要限制

- **7 天过期**：免费 Apple ID 签名的 App 7 天后无法打开。Sideloadly 有「自动刷新」功能可以定期重签，或每 7 天重新走一次第三步。
- **每设备最多 3 个自签 App**：如果 iPhone 上已经有 3 个，需要先删掉一个。
- **按键触发是实验性能力**：`MWDATInputs` 在开发者模式下可用，但需要在 Wearables Developer Center 为应用启用；未启用时首页会显示监听失败，手机上的「拍照并识别」按钮仍可用。
- **眼镜会话占用**：一副眼镜同时只能有一个 DAT 会话，用本 App 前先确保 Meta AI 没在用眼镜。
- **编译未在本机验证**：本机没有 Xcode，workflow 依据 GitHub `macos-26` runner 官方镜像（预装 Xcode 26.4.1）编写。若云端编译报错，把 Actions 日志里的错误贴给我，我按实际 API 调整。

## 编译失败排查

| 报错 | 原因 | 处理 |
|---|---|---|
| `No such file: Xcode_26.4.app` | runner 镜像更新换路径 | 把 workflow 里 `xcode-select -s` 的路径改成日志里列出的实际路径 |
| `No signing certificate` | 未签名标志没生效 | 确认 workflow 里四个 `CODE_SIGN_*` 覆盖参数都在 |
| SPM 拉取失败 | 网络抖动 | Actions 页面点 **Re-run all jobs** 重试 |
| scheme not found | scheme 文件没提交 | 确认 `.xcodeproj/xcshareddata/xcschemes/RayVision.xcscheme` 已在仓库里 |
