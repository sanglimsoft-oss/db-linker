<p align="center">
  <img src="assets/images/app_logo.png" width="120" alt="DB Linker Logo" />
</p>

<h1 align="center">DB Linker</h1>

<p align="center">
  <strong>Connect your databases. Query from your device. No server required.</strong>
</p>

<p align="center">
  <a href="README_ko.md">한국어</a> · <a href="README_zh.md">中文</a> · <a href="README_ru.md">Русский</a> · <a href="README_es.md">Español</a> · <a href="README_ja.md">日本語</a>
</p>

DB Linker is an open-source app by SanglimSoft for iOS and Android. It connects directly from your device to
**Supabase** projects and **Pinecone** indexes. No backend server of ours, no login, no data collection.

| Connections | Connection | Shell |
|---|---|---|
| <img src="docs/home.png" width="240" alt="List of saved connections"> | <img src="docs/detail.png" width="240" alt="Actions for one Supabase connection"> | <img src="docs/shell.png" width="240" alt="psql-style shell showing connection info"> |

## Features

- **Connections**: Supabase (project URL + anon key) or Pinecone (index host + API key), with folders and a
  connection check
- **Supabase tables**: discover tables and columns, page through rows, filter and sort, view the schema,
  insert, edit and delete rows
- **Saved filters**: keep a table's filters and sort order as named presets
- **Charts**: draw numeric columns of a result as a bar chart
- **Export**: copy or export results as CSV or Markdown
- **RPC**: run Postgres functions with generated forms
- **Shell**: a psql-style screen with `\dt`, `\d`, `\df`, `\x`, `\conninfo`, simple `SELECT` queries
  (`WHERE` joined by `AND`, `ORDER BY`, `LIMIT`, `OFFSET`) and `rpc` calls. It is not a full SQL client.
- **Pinecone**: index stats, namespaces and vector similarity search with metadata filters
- **Embedding API** (optional): OpenAI-compatible or Hugging Face endpoints turn text into vectors for search
- Six languages (English, 한국어, 中文, Русский, Español, 日本語), light and dark

## Security

- API keys are kept with `flutter_secure_storage` (iOS Keychain, Android encrypted storage)
- Saved connections and shell history are encrypted on the device
- `http://` addresses are upgraded to `https://`
- The app talks only to the services you configure

## Layout

- `lib/screens` - home, connection, query, shell, settings and onboarding screens
- `lib/services` - Supabase, Pinecone, embedding, shell commands and local storage
- `lib/providers` - Riverpod state
- `lib/core` - theme, strings and shared widgets
- Look and shared settings rows: [sanglimsoft_design](https://github.com/sanglimsoft-oss/design)

## Build

Needs Flutter 3.47 or later. To run on an iOS device, select your own team in Xcode.

```sh
git clone https://github.com/sanglimsoft-oss/db-linker.git
cd db-linker
flutter pub get
flutter run
flutter test
```

## License

MIT. See `LICENSE`.
