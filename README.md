<div align="center">

# 🔗 DB Linker

**모바일 DB 클라이언트** — Supabase·Pinecone 등 외부 데이터베이스에 서버 없이 직접 연결하고 쿼리하는 Flutter 앱

<a href="https://flutter.dev"><img src="https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white" style="display:inline-block; margin:2px;" /></a>
<a href="https://dart.dev"><img src="https://img.shields.io/badge/Dart-3.x-0175C2?style=for-the-badge&logo=dart&logoColor=white" style="display:inline-block; margin:2px;" /></a>
<a href="https://supabase.com"><img src="https://img.shields.io/badge/Supabase-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white" style="display:inline-block; margin:2px;" /></a>
<a href="https://www.pinecone.io"><img src="https://img.shields.io/badge/Pinecone-000000?style=for-the-badge&logoColor=white" style="display:inline-block; margin:2px;" /></a>

<br/>

<img src="https://img.shields.io/badge/iOS-000000?style=flat-square&logo=apple&logoColor=white" style="display:inline-block; margin:2px;" />
<img src="https://img.shields.io/badge/Android-3DDC84?style=flat-square&logo=android&logoColor=white" style="display:inline-block; margin:2px;" />
<img src="https://img.shields.io/badge/version-1.4.0%2B7-blue?style=flat-square" style="display:inline-block; margin:2px;" />
<img src="https://img.shields.io/badge/license-MIT-green?style=flat-square" style="display:inline-block; margin:2px;" />

<br/>

[🐛 버그 신고](../../issues/new?template=bug_report.md) · [💡 기능 제안](../../issues/new?template=feature_request.md)

</div>

---

## 목차

1. [소개](#소개)
2. [스크린샷](#스크린샷)
3. [주요 기능](#주요-기능)
4. [기술 스택](#기술-스택)
5. [아키텍처](#아키텍처)
6. [데이터 흐름](#데이터-흐름)
7. [설정 및 실행](#설정-및-실행)
8. [빌드 & 배포](#빌드--배포)
9. [Roadmap](#roadmap)
10. [라이선스](#라이선스)

---

## 소개

**DB Linker**는 Supabase, Pinecone 등 외부 데이터베이스에 서버 없이 모바일 기기에서 직접 연결·쿼리하는 Flutter 앱입니다.
LLM 챗봇으로 자연어 DB 질의, psql 스타일 셸, 벡터 유사도 검색까지 하나의 앱에서 제공합니다.

> 서버도, 로그인도, 데이터 수집도 없이 — 내 DB에 직접 연결.

<div align="right"><a href="#목차">↑ 맨 위로</a></div>

---

## 스크린샷

<!-- 스크린샷을 docs/screenshots/ 폴더에 추가 후 아래 경로를 업데이트하세요 -->

<div align="right"><a href="#목차">↑ 맨 위로</a></div>

---

## 주요 기능

| 기능 | 설명 |
|------|------|
| **Supabase 연결** | Project URL + Anon Key로 테이블 조회, 필터·정렬, RPC 함수 실행 |
| **Pinecone 연결** | Index Host + API Key로 벡터 유사도 검색 및 메타데이터 필터링 |
| **LLM 챗봇** | OpenAI, Anthropic, Groq, Ollama 등 다양한 LLM으로 자연어 DB 질의 |
| **임베딩 API** | OpenAI / HuggingFace 호환 텍스트 임베딩으로 벡터 검색 |
| **Shell** | psql 스타일 터미널에서 SQL 쿼리 및 RPC 호출 |
| **보안 저장** | API 키를 OS 수준 암호화 저장 (iOS Keychain / Android EncryptedSharedPreferences) |
| **오프라인 우선** | 로그인·서버·데이터 수집 없음 |
| **6개 언어** | 한국어, English, 中文, Русский, Español, 日本語 |

<div align="right"><a href="#목차">↑ 맨 위로</a></div>

---

## 기술 스택

| 레이어 | 기술 | 역할 |
|--------|------|------|
| **프론트엔드** | Flutter 3.x, Dart 3.x | 크로스플랫폼 모바일 앱 |
| **상태 관리** | Riverpod 2 | 반응형 의존성 주입 |
| **네비게이션** | go_router 14 | 선언적 딥링크 라우팅 |
| **로컬 저장소** | Hive 2 + hive_flutter | 연결 프로필 암호화 캐싱 |
| **보안** | flutter_secure_storage | API 키 암호화 저장 |
| **Supabase 클라이언트** | supabase (pure Dart) | 런타임 동적 클라이언트 생성 |
| **HTTP 클라이언트** | Dio 5 | Pinecone REST API 통신 |
| **국제화** | flutter_localizations | 6개 언어 지원 |
| **라이선스** | MIT | 오픈소스 |

<div align="right"><a href="#목차">↑ 맨 위로</a></div>

---

## 아키텍처

### Feature-First 레이어드 아키텍처

```
Feature
├── data/
│   ├── datasources/     # 외부 DB 연결 (Supabase, Pinecone, LLM API)
│   ├── models/          # 연결 설정, 쿼리 결과 DTO
│   └── repositories/    # domain 인터페이스 구현체
├── domain/
│   ├── entities/        # Connection, QueryResult, Message 등
│   ├── repositories/    # 추상 인터페이스
│   └── usecases/        # 쿼리 실행, 벡터 검색, 챗봇 응답
└── presentation/
    ├── screens/         # 연결 목록, 쿼리 화면, 챗봇, 셸
    ├── viewmodels/      # Riverpod 프로바이더 & 상태 관리
    └── widgets/         # 재사용 UI 컴포넌트
```

### 핵심 설계 원칙

**동적 DB 클라이언트:**

```dart
// 런타임에 서로 다른 URL + Key로 클라이언트 동적 생성
final client = SupabaseClient(url, anonKey);
```

- **Zero Server** — 앱이 DB에 직접 연결, 중간 서버 없음
- **Secure by Default** — API 키는 OS Keychain / EncryptedSharedPreferences에만 저장
- **Provider Agnostic** — LLM·임베딩 제공자를 설정으로 교체 가능

<div align="right"><a href="#목차">↑ 맨 위로</a></div>

---

## 데이터 흐름

### Supabase 쿼리 흐름

```
연결 프로필 선택 (Hive 로컬 저장소)
       ↓
동적 SupabaseClient 생성 (URL + Key)
       ↓
테이블 선택 + 필터 설정
       ↓
Supabase REST API 직접 호출
       ↓
결과 파싱 → 테이블 UI 렌더링
```

### LLM 챗봇 흐름

```
자연어 질문 입력
       ↓
임베딩 API → 쿼리 벡터 생성 (선택)
       ↓
LLM API 호출 (OpenAI / Anthropic / Groq / Ollama)
       ↓
응답 스트리밍 → 채팅 UI 렌더링
```

<div align="right"><a href="#목차">↑ 맨 위로</a></div>

---

## 설정 및 실행

### 요구사항

- Flutter **3.x** / Dart **3.x**
- Android Studio 또는 VS Code
- Supabase 또는 Pinecone 프로젝트 (선택)

### 설치

```bash
# 1. 의존성 설치
flutter pub get

# 2. 실행
flutter run
```

<div align="right"><a href="#목차">↑ 맨 위로</a></div>

---

## 빌드 & 배포

```bash
# Android 릴리즈 빌드
flutter build appbundle --release

# iOS 릴리즈 빌드
flutter build ipa
```

| 항목 | Android | iOS |
|------|---------|-----|
| 최소 SDK | API 21+ | iOS 12+ |
| 서명 | `key.properties` (keystore) | Xcode 자동 서명 |
| 라이선스 | MIT | MIT |

<div align="right"><a href="#목차">↑ 맨 위로</a></div>

---

## Roadmap

- [x] Supabase 연결 (테이블 조회, 필터, 정렬, RPC)
- [x] Pinecone 연결 (벡터 검색, 메타데이터 필터)
- [x] LLM 챗봇 (OpenAI, Anthropic, Groq, Ollama)
- [x] 임베딩 API 연동
- [x] psql 스타일 Shell
- [x] OS 수준 API 키 암호화 저장
- [x] 6개 언어 지원 (한국어, English, 中文, Русский, Español, 日本語)
- [ ] Firebase / Firestore 연결
- [ ] MongoDB Atlas 연결
- [ ] SQL 쿼리 자동완성
- [ ] 쿼리 결과 CSV 내보내기
- [ ] 연결 프로필 가져오기/내보내기

<div align="right"><a href="#목차">↑ 맨 위로</a></div>

---

## 라이선스

이 프로젝트는 **MIT 라이선스** 오픈소스 프로젝트입니다.

Copyright © 2024–2026 DB Linker Contributors. All rights reserved.
