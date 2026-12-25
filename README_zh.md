<p align="center">
  <img src="assets/images/app_logo.png" width="120" alt="DB Linker Logo" />
</p>

<h1 align="center">DB Linker</h1>

<p align="center">
  <strong>连接数据库，从设备直接查询。无需服务器。</strong>
</p>

<p align="center">
  <a href="README.md">🌐 其他语言</a>
</p>

---

## 什么是 DB Linker？

DB Linker 是一款 Flutter 移动应用，可以从您的设备直接连接到 **Supabase** 和 **Pinecone** 等外部数据库。无需后端服务器、无需登录、无数据收集 — 您的数据库凭据安全存储在手机本地。

可以把它想象成一个**便携式数据库客户端**，内置了 AI 功能。

---

## 主要功能

### 🗄️ Supabase 连接
- 通过 **项目 URL + Anon Key** 连接
- 自动发现所有表、列、类型、主键
- 支持分页、过滤、排序浏览数据
- 通过自动生成的表单执行 RPC（Postgres 函数）

### 🌲 Pinecone 连接
- 通过 **Index Host + API Key** 连接
- 自动检测向量维度和命名空间
- 支持元数据过滤的向量相似度搜索

### 🤖 LLM 聊天机器人
- 理解数据库结构的 AI 聊天机器人
- 支持 **OpenAI、Anthropic、Groq、Ollama** 等
- 用自然语言提问，获得 SQL 感知的回答

### 🔤 Embedding API
- 兼容 OpenAI 和 HuggingFace 嵌入端点
- 在应用内将文本转换为向量，用于 Pinecone 搜索

### 🔒 安全优先
- API 密钥存储在 **操作系统级加密存储** 中（iOS Keychain / Android EncryptedSharedPreferences）
- 数据不会离开您的设备 — 一切都在本地
- 所有外部通信使用 HTTPS

---

## 使用场景

### 1. 个人/小型企业数据库管理

假设您经营一家使用 Supabase 后端的小型企业。无需每次都打开笔记本电脑访问 Supabase 面板，用 DB Linker 在手机上即可：

- **查看今日订单** — 打开 `orders` 表，按 `created_at > 今天` 过滤
- **查找客户** — 在 `users` 表中按邮箱或姓名过滤
- **更新库存** — 浏览 `products`，按 `stock` 升序排列查看低库存商品
- **运行报表** — 直接在应用中执行 RPC 函数，如 `get_monthly_revenue(month := '2026-03')`

> 非常适合管理自己 Supabase 后端的餐厅老板、自由职业者、小型店铺经营者。

### 2. 定制法律聊天机器人应用

如果您正在构建个人法律助手：

- **Supabase** 存储法律文档元数据（案件编号、日期、类别）
- **Pinecone** 存储实际文档内容的向量嵌入
- **LLM**（如 Claude 或 GPT）提供自然语言问答

使用 DB Linker 您可以：

- **搜索法律判例** — 粘贴嵌入向量或输入查询，通过 Pinecone 查找类似案例
- **浏览案件元数据** — 按类别、日期范围或管辖区过滤 Supabase 表
- **向 AI 聊天机器人提问** — "加州租户驱逐纠纷的相关判例有哪些？"
- **验证数据** — 通过浏览实际表行来交叉验证聊天机器人的回答

> 非常适合法律专业人士或构建特定领域 RAG（检索增强生成）系统的人。

### 3. AI/ML 开发与调试

如果您是使用向量数据库和嵌入的开发者：

- **检查 Pinecone 索引** — 查看维度、命名空间分布、总向量数
- **测试嵌入质量** — 粘贴向量，查看返回的相似结果
- **调试 RAG 管道** — 在接入应用前验证嵌入是否返回相关结果
- **快速 Supabase 查询** — 检查数据采集管道是否正确写入行

> 非常适合 ML 工程师、AI 开发者以及构建 RAG 应用的所有人。

### 4. 移动数据库管理工具

为需要随时随地快速访问的开发者和 DBA 准备：

- **生产环境监控** — 快速查看表行数、最新条目
- **数据验证** — 确认部署是否写入了预期数据
- **RPC 测试** — 无需编写 SQL 即可测试 Postgres 函数
- **多数据库管理** — 保存多个 Supabase 和 Pinecone 连接并在它们之间切换

---

## 技术栈

| 类别 | 技术 |
|------|------|
| 框架 | Flutter |
| 状态管理 | Riverpod |
| 路由 | go_router |
| 本地存储 | Hive |
| API 密钥安全 | flutter_secure_storage |
| Supabase 客户端 | supabase（动态创建） |
| HTTP 客户端 | Dio（Pinecone REST API） |

---

## 快速开始

```bash
# 克隆仓库
git clone https://github.com/sanglimsoft-oss/db-linker.git
cd db-linker

# 安装依赖
flutter pub get

# 运行应用
flutter run
```

### 前提条件

- Flutter 3.x+
- Dart 3.x+
- Supabase 项目或 Pinecone 索引（实际使用时需要）

---

## 安全性

- API 密钥通过 **flutter_secure_storage** 保存在操作系统级加密存储中
  - iOS: Keychain
  - Android: EncryptedSharedPreferences
- 仅非敏感信息（连接 URL）以明文存储在 Hive 中
- 所有外部通信均使用 HTTPS
- 无分析、无遥测、无数据收集

---

## 支持的语言

| 语言 | 代码 |
|------|------|
| English | en |
| 한국어 | ko |
| 中文 | zh |
| Русский | ru |
| Español | es |
| 日本語 | ja |
