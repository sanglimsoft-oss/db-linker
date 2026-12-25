<p align="center">
  <img src="assets/images/app_logo.png" width="120" alt="DB Linker Logo" />
</p>

<h1 align="center">DB Linker</h1>

<p align="center">
  <strong>Connect your databases. Query from your device. No server required.</strong>
</p>

<p align="center">
  <a href="README.md">🌐 Other Languages</a>
</p>

---

## What is DB Linker?

DB Linker is a Flutter mobile app that connects directly to external databases like **Supabase** and **Pinecone** from your device. No backend server, no login, no data collection — just your database credentials stored securely on your phone.

Think of it as a **portable database client** with AI-powered features built in.

---

## Key Features

### 🗄️ Supabase Connection
- Connect using **Project URL + Anon Key**
- Auto-discover all tables, columns, types, primary keys
- Browse data with pagination, filtering, and sorting
- Execute RPC (Postgres functions) with auto-generated forms

### 🌲 Pinecone Connection
- Connect using **Index Host + API Key**
- Auto-detect vector dimensions and namespaces
- Perform vector similarity search with metadata filtering

### 🤖 LLM Chatbot
- AI-powered chatbot that understands your database schema
- Supports **OpenAI, Anthropic, Groq, Ollama** and more
- Ask questions in natural language, get SQL-aware answers

### 🔤 Embedding API
- Compatible with OpenAI and HuggingFace embedding endpoints
- Convert text to vectors for Pinecone search directly in-app

### 🔒 Security First
- API keys stored in **OS-level encrypted storage** (iOS Keychain / Android EncryptedSharedPreferences)
- No data leaves your device — everything is local
- All external communication uses HTTPS

---

## Use Cases

### 1. Personal / Small Business Database Management

You run a small business with a Supabase backend. Instead of opening a laptop and navigating the Supabase dashboard every time, you use DB Linker on your phone to:

- **Check today's orders** — open the `orders` table, filter by `created_at > today`
- **Look up a customer** — filter the `users` table by email or name
- **Update inventory** — browse `products`, sort by `stock` ascending to see low-stock items
- **Run reports** — execute an RPC function like `get_monthly_revenue(month := '2026-03')` directly from the app

> Perfect for restaurant owners, freelancers, small shop owners who manage their own Supabase backend.

### 2. Custom Legal Chatbot App

You're building a personal legal assistant. Your setup:

- **Supabase** stores your legal document metadata (case numbers, dates, categories)
- **Pinecone** stores vector embeddings of the actual document contents
- **LLM** (e.g., Claude or GPT) provides natural language Q&A

With DB Linker you can:

- **Search legal precedents** — paste an embedding vector or type a query to find similar cases via Pinecone
- **Browse case metadata** — filter Supabase tables by category, date range, or jurisdiction
- **Ask the AI chatbot** — "What are the relevant precedents for tenant eviction disputes in California?"
- **Verify data** — cross-reference the chatbot's answers by browsing the actual table rows

> Ideal for law professionals or anyone building a domain-specific RAG (Retrieval-Augmented Generation) system.

### 3. AI/ML Development & Debugging

You're a developer working with vector databases and embeddings:

- **Inspect Pinecone indexes** — check dimensions, namespace distribution, total vector counts
- **Test embedding quality** — paste vectors and see what similar results come back
- **Debug RAG pipelines** — verify that your embeddings are returning relevant results before wiring them into your app
- **Quick Supabase queries** — check if your data ingestion pipeline is writing rows correctly

> Great for ML engineers, AI developers, and anyone building RAG applications.

### 4. Mobile Database Admin Tool

For developers and DBAs who need quick access on the go:

- **Production monitoring** — quickly check table row counts, latest entries
- **Data verification** — confirm that a deployment wrote the expected data
- **RPC testing** — test Postgres functions without writing SQL
- **Multi-DB management** — save multiple Supabase and Pinecone connections and switch between them

---

## Tech Stack

| Category | Technology |
|----------|-----------|
| Framework | Flutter |
| State Management | Riverpod |
| Routing | go_router |
| Local Storage | Hive |
| API Key Security | flutter_secure_storage |
| Supabase Client | supabase (dynamic) |
| HTTP Client | Dio (Pinecone REST API) |

---

## Getting Started

```bash
# Clone the repository
git clone https://github.com/sanglimsoft-oss/db-linker.git
cd db-linker

# Install dependencies
flutter pub get

# Run the app
flutter run
```

### Prerequisites

- Flutter 3.x+
- Dart 3.x+
- A Supabase project or Pinecone index (for actual use)

---

## Project Structure

```
lib/
├── main.dart                 # App entry point (Hive init)
├── app.dart                  # MaterialApp + GoRouter
├── core/
│   ├── constants/            # Constants
│   ├── l10n/                 # Localization (6 languages)
│   └── theme/                # Theme
├── models/
│   └── db_connection.dart    # DB connection model + Hive adapter
├── services/
│   ├── secure_storage_service.dart     # Secure API key storage
│   ├── connection_repository.dart      # Connection CRUD
│   ├── supabase_query_service.dart     # Dynamic Supabase client
│   ├── pinecone_service.dart           # Pinecone REST API
│   ├── embedding_service.dart          # Embedding API
│   └── llm_service.dart               # LLM chatbot service
├── providers/                # Riverpod providers
├── screens/
│   ├── home/                 # Home (connection list)
│   ├── connection/           # Add/detail connections
│   ├── query/                # Supabase table view, Pinecone vector search
│   ├── settings/             # Settings & API setup
│   └── onboarding/           # Onboarding flow
├── widgets/
└── router/
    └── app_router.dart       # Route config
```

---

## Security

- API keys are stored in OS-level encrypted storage via **flutter_secure_storage**
  - iOS: Keychain
  - Android: EncryptedSharedPreferences
- Only non-sensitive info (connection URLs) is stored in Hive as plaintext
- All external communication uses HTTPS
- No analytics, no telemetry, no data collection

---

## Supported Languages

| Language | Code |
|----------|------|
| English | en |
| 한국어 | ko |
| 中文 | zh |
| Русский | ru |
| Español | es |
| 日本語 | ja |
