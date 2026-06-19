# 天气助手 — Flutter App

天气推送智能体的移动端 App，支持 iOS + Android。

## 功能

- 手机号验证码登录/注册
- 实时天气 + 7天预报 + 逐小时预报
- AI 天气聊天助手
- 衣橱管理（分类、厚度、风格）
- GPS 位置上报 + 实时天气检查
- 定时推送偏好设置
- APNs / 厂商推送通知

## 快速开始

```bash
flutter pub get
# iOS
cd ios && pod install && cd ..
flutter run

# Android
flutter run
```

## CI/CD

使用 Codemagic 自动构建，配置见 `codemagic.yaml`。

## 后端

后端仓库: `../` (Go API Server + Cron Server)
