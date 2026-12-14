# AI 产品经理学习助手

面向小白学习 AI 产品经理的跨端应用：**安卓 App + Windows 桌面版 + 网页版** 一套代码三端通用，数据云端同步；每日自动抓取 AI 行业资讯，英文内容自动翻译成中文。

## 功能规划（第 1 期）

- 账号登录（邮箱 + 密码）
- 每日 AI 行业资讯流：自动分类、搜索、收藏、稍后读、已读标记
- 英文资讯自动翻译（标题 + 摘要入库即译，支持一键全文翻译）
- 跨端云端同步（手机 / 电脑 / 网页数据互通）

后续：AI 产品经理系统课程（7 大模块）、学习打卡与进度、笔记系统、AI 术语词典、每日 AI 简报。

## 目录结构

```
ai-pm-assistant/
├── app/                     Flutter 应用（安卓 + Windows + 网页，一套代码）
├── backend/                 每日资讯抓取与英文自动翻译脚本（Node.js）
├── supabase/schema.sql      云端数据库结构与安全策略
├── .github/workflows/       自动构建三端安装包 + 每日定时抓取
└── README.md
```

## 本地开发

本机 Flutter SDK 位于 `D:\Ai\Harness\tools\flutter`，构建示例：

```powershell
..\tools\flutter\bin\flutter.bat build web
```

应用需要两个编译参数（构建时注入，不写入代码库）：

```
--dart-define=SUPABASE_URL=<你的 Supabase 项目地址>
--dart-define=SUPABASE_ANON_KEY=<anon public key>
```

## 部署与使用指引

详见 `docs/部署指引.md`（构建完成后补充图文步骤）。
