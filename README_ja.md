<p align="center">
  <img src="assets/images/app_logo.png" width="120" alt="DB Linker Logo" />
</p>

<h1 align="center">DB Linker</h1>

<p align="center">
  <strong>データベースに接続。デバイスから直接クエリ。サーバー不要。</strong>
</p>

<p align="center">
  <a href="README.md">🌐 他の言語</a>
</p>

---

## DB Linkerとは？

DB Linkerは、**Supabase**や**Pinecone**などの外部データベースにデバイスから直接接続するFlutterモバイルアプリです。バックエンドサーバー不要、ログイン不要、データ収集なし — データベースの認証情報がスマートフォンに安全に保存されるだけです。

AI機能を内蔵した**ポータブルデータベースクライアント**と考えてください。

---

## 主な機能

### 🗄️ Supabase接続
- **プロジェクトURL + Anon Key**で接続
- すべてのテーブル、カラム、型、プライマリキーを自動検出
- ページネーション、フィルタリング、ソートでデータを閲覧
- 自動生成フォームでRPC（Postgres関数）を実行

### 🌲 Pinecone接続
- **Index Host + API Key**で接続
- ベクトル次元とネームスペースを自動検出
- メタデータフィルタリング付きベクトル類似度検索

### 🤖 LLMチャットボット
- データベーススキーマを理解するAIチャットボット
- **OpenAI、Anthropic、Groq、Ollama**などをサポート
- 自然言語で質問し、SQL対応の回答を取得

### 🔤 Embedding API
- OpenAIおよびHuggingFace互換の埋め込みエンドポイント
- アプリ内でテキストをベクトルに変換してPinecone検索

### 🔒 セキュリティファースト
- APIキーは**OSレベルの暗号化ストレージ**に保存（iOS Keychain / Android EncryptedSharedPreferences）
- データはデバイスの外に出ません — すべてローカル
- すべての外部通信はHTTPSを使用

---

## ユースケース

### 1. 個人・中小企業のデータベース管理

Supabaseバックエンドで小規模ビジネスを運営しているとします。毎回ノートパソコンを開いてSupabaseダッシュボードにアクセスする代わりに、DB Linkerでスマートフォンから：

- **今日の注文を確認** — `orders`テーブルを開き、`created_at > 今日`でフィルタ
- **顧客を検索** — `users`テーブルをメールや名前でフィルタ
- **在庫を更新** — `products`を閲覧、`stock`の昇順ソートで在庫不足の商品を確認
- **レポートを実行** — アプリから直接`get_monthly_revenue(month := '2026-03')`のようなRPC関数を実行

> 自分のSupabaseバックエンドを管理するレストランオーナー、フリーランサー、小規模ショップオーナーに最適です。

### 2. カスタム法律チャットボットアプリ

個人向け法律アシスタントを構築している場合：

- **Supabase**に法律文書のメタデータを保存（事件番号、日付、カテゴリ）
- **Pinecone**に実際の文書内容のベクトル埋め込みを保存
- **LLM**（例：ClaudeまたはGPT）で自然言語Q&Aを提供

DB Linkerでできること：

- **法律判例を検索** — 埋め込みベクトルを貼り付けるかクエリを入力して、Pineconeで類似ケースを検索
- **事件メタデータを閲覧** — カテゴリ、日付範囲、管轄区域でSupabaseテーブルをフィルタ
- **AIチャットボットに質問** — 「カリフォルニア州のテナント立ち退き紛争に関する判例は？」
- **データを検証** — 実際のテーブル行を閲覧してチャットボットの回答をクロスチェック

> 法律専門家やドメイン特化型RAG（検索拡張生成）システムを構築する方に最適です。

### 3. AI/ML開発とデバッグ

ベクトルデータベースと埋め込みを扱う開発者なら：

- **Pineconeインデックスを検査** — 次元、ネームスペース分布、総ベクトル数を確認
- **埋め込み品質をテスト** — ベクトルを貼り付けて、どんな類似結果が返ってくるか確認
- **RAGパイプラインをデバッグ** — アプリに接続する前に埋め込みが関連結果を返すか検証
- **素早いSupabaseクエリ** — データ取り込みパイプラインが正しく行を書き込んでいるか確認

> MLエンジニア、AI開発者、RAGアプリケーションを構築するすべての方に最適です。

### 4. モバイルデータベース管理ツール

外出先で素早いアクセスが必要な開発者やDBA向け：

- **本番環境の監視** — テーブルの行数、最新エントリを素早く確認
- **データ検証** — デプロイが期待されたデータを書き込んだか確認
- **RPCテスト** — SQLを書かずにPostgres関数をテスト
- **マルチDB管理** — 複数のSupabaseとPinecone接続を保存して切り替え

---

## 技術スタック

| カテゴリ | テクノロジー |
|---------|------------|
| フレームワーク | Flutter |
| 状態管理 | Riverpod |
| ルーティング | go_router |
| ローカルストレージ | Hive |
| APIキーセキュリティ | flutter_secure_storage |
| Supabaseクライアント | supabase（動的） |
| HTTPクライアント | Dio（Pinecone REST API） |

---

## はじめに

```bash
# リポジトリをクローン
git clone https://github.com/sanglimsoft-oss/db-linker.git
cd db-linker

# 依存関係をインストール
flutter pub get

# アプリを実行
flutter run
```

### 前提条件

- Flutter 3.x+
- Dart 3.x+
- Supabaseプロジェクトまたは Pineconeインデックス（実際の使用時）

---

## セキュリティ

- APIキーは**flutter_secure_storage**を通じてOSレベルの暗号化ストレージに保存
  - iOS: Keychain
  - Android: EncryptedSharedPreferences
- 非機密情報（接続URL）のみがHiveにプレーンテキストで保存
- すべての外部通信はHTTPSを使用
- アナリティクス、テレメトリー、データ収集なし

---

## 対応言語

| 言語 | コード |
|------|--------|
| English | en |
| 한국어 | ko |
| 中文 | zh |
| Русский | ru |
| Español | es |
| 日本語 | ja |
