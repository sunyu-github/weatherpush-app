#!/bin/bash
# ============================================
# 天气推送智能体 — Flutter App 初始化脚本
# 在安装了 Flutter 的机器上运行
# ============================================

set -e

echo "=== 天气推送智能体 Flutter App 初始化 ==="
echo ""

# 检查 Flutter
if ! command -v flutter &> /dev/null; then
    echo "❌ 未找到 Flutter SDK，请先安装 Flutter"
    echo "   访问 https://docs.flutter.dev/get-started/install"
    exit 1
fi

echo "✅ Flutter $(flutter --version | head -1)"

# 安装依赖
echo ""
echo "=== 安装 Flutter 依赖 ==="
flutter pub get

# 配置 Android
echo ""
echo "=== Android 配置 ==="
echo "请确保已有 Android SDK (API 34+)，可通过 flutter doctor 检查"

# 配置 iOS
echo ""
echo "=== iOS 配置 ==="
echo "iOS 项目需要 CocoaPods 安装依赖:"
echo "  cd ios && pod install"

# 生成 iOS 配置
if [ -d "ios" ]; then
    echo "  - Info.plist 已存在"
    echo "  - 注意: 需要在 Xcode 中配置推送证书和 Capabilities"
fi

echo ""
echo "=== 厂商推送配置 ==="
echo "如需厂商推送，请在以下文件中填入你的 App Key:"
echo "  android/app/build.gradle    — 推送 SDK 版本号"
echo "  android/app/src/main/AndroidManifest.xml — HW_APP_ID"
echo ""
echo "=== Apple APNs 配置 ==="
echo "iOS 推送需要在 Apple Developer Center 中:"
echo "  1. 创建推送证书 (APNs key)"
echo "  2. 打开 Xcode -> Signing & Capabilities -> Push Notifications"
echo "  3. 在 .env 中填入 APPLE_TEAM_ID / APPLE_KEY_ID / APPLE_PRIVATE_KEY"
echo ""
echo "=== 后端地址配置 ==="
echo "修改 lib/api/api_client.dart 中的 _defaultBase 为你的服务器地址"
echo "  Android 模拟器: http://10.0.2.2:8080"
echo "  真机调试: http://你的电脑IP:8080"
echo "  生产环境: https://your-domain.com"
echo ""
echo "=== 运行 ==="
echo "# Android"
echo "  flutter run"
echo ""
echo "# iOS"
echo "  cd ios && pod install && cd .."
echo "  flutter run"
echo ""
echo "=== 完成 ==="
