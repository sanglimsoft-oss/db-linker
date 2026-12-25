<p align="center">
  <img src="assets/images/app_logo.png" width="120" alt="DB Linker Logo" />
</p>

<h1 align="center">DB Linker</h1>

<p align="center">
  <strong>데이터베이스를 연결하고, 기기에서 직접 쿼리하세요. 서버 불필요.</strong>
</p>

<p align="center">
  <a href="README.md">🌐 다른 언어</a>
</p>

---

## DB Linker란?

DB Linker는 **Supabase**와 **Pinecone** 같은 외부 데이터베이스에 기기에서 직접 연결하는 Flutter 모바일 앱입니다. 백엔드 서버도, 로그인도, 데이터 수집도 없습니다 — 데이터베이스 인증 정보만 휴대폰에 안전하게 저장됩니다.

**휴대용 데이터베이스 클라이언트**에 AI 기능이 내장된 앱이라고 생각하시면 됩니다.

---

## 주요 기능

### 🗄️ Supabase 연결
- **프로젝트 URL + Anon Key**로 연결
- 모든 테이블, 컬럼, 타입, 기본 키 자동 탐색
- 페이지네이션, 필터링, 정렬로 데이터 탐색
- 자동 생성 폼으로 RPC (Postgres 함수) 실행

### 🌲 Pinecone 연결
- **Index Host + API Key**로 연결
- 벡터 차원 및 네임스페이스 자동 감지
- 메타데이터 필터링으로 벡터 유사도 검색

### 🤖 LLM 챗봇
- 데이터베이스 스키마를 이해하는 AI 챗봇
- **OpenAI, Anthropic, Groq, Ollama** 등 지원
- 자연어로 질문하면 SQL 인식 답변 제공

### 🔤 임베딩 API
- OpenAI, HuggingFace 호환 임베딩 엔드포인트 지원
- 앱 내에서 텍스트를 벡터로 변환하여 Pinecone 검색

### 🔒 보안 우선
- API 키는 **OS 수준 암호화 저장소** (iOS Keychain / Android EncryptedSharedPreferences)에 저장
- 데이터는 기기 밖으로 나가지 않음 — 모든 것이 로컬
- 모든 외부 통신은 HTTPS 사용

---

## 활용 사례

### 1. 개인/소규모 비즈니스 데이터베이스 관리

Supabase 백엔드로 소규모 비즈니스를 운영하고 있다고 가정합니다. 매번 노트북을 열고 Supabase 대시보드에 접속하는 대신, DB Linker로 휴대폰에서:

- **오늘의 주문 확인** — `orders` 테이블을 열고, `created_at > 오늘`로 필터
- **고객 조회** — `users` 테이블에서 이메일이나 이름으로 필터
- **재고 업데이트** — `products` 탐색, `stock` 오름차순 정렬로 재고 부족 품목 확인
- **보고서 실행** — 앱에서 직접 `get_monthly_revenue(month := '2026-03')` 같은 RPC 함수 실행

> 자체 Supabase 백엔드를 관리하는 식당 사장님, 프리랜서, 소규모 쇼핑몰 운영자에게 딱입니다.

### 2. 맞춤형 법률 챗봇 앱

개인용 법률 어시스턴트를 만들고 있다면:

- **Supabase**에 법률 문서 메타데이터 저장 (사건 번호, 날짜, 카테고리)
- **Pinecone**에 실제 문서 내용의 벡터 임베딩 저장
- **LLM** (예: Claude 또는 GPT)으로 자연어 Q&A 제공

DB Linker로 할 수 있는 것:

- **법률 판례 검색** — 임베딩 벡터를 붙여넣거나 쿼리를 입력해서 Pinecone에서 유사 사례 검색
- **사건 메타데이터 탐색** — 카테고리, 날짜 범위, 관할권으로 Supabase 테이블 필터링
- **AI 챗봇에게 질문** — "캘리포니아 세입자 퇴거 분쟁에 관련된 판례는?"
- **데이터 검증** — 실제 테이블 행을 직접 확인하여 챗봇 답변을 교차 검증

> 법률 전문가나 도메인 특화 RAG (검색 증강 생성) 시스템을 구축하는 분들에게 이상적입니다.

### 3. AI/ML 개발 및 디버깅

벡터 데이터베이스와 임베딩을 다루는 개발자라면:

- **Pinecone 인덱스 검사** — 차원, 네임스페이스 분포, 총 벡터 수 확인
- **임베딩 품질 테스트** — 벡터를 붙여넣고 어떤 유사 결과가 나오는지 확인
- **RAG 파이프라인 디버깅** — 앱에 연결하기 전에 임베딩이 관련 결과를 반환하는지 검증
- **빠른 Supabase 쿼리** — 데이터 수집 파이프라인이 행을 올바르게 쓰고 있는지 확인

> ML 엔지니어, AI 개발자, RAG 애플리케이션을 만드는 모든 분들에게 적합합니다.

### 4. 모바일 데이터베이스 관리 도구

이동 중 빠른 접근이 필요한 개발자 및 DBA를 위한:

- **프로덕션 모니터링** — 테이블 행 수, 최신 항목 빠르게 확인
- **데이터 검증** — 배포가 예상 데이터를 기록했는지 확인
- **RPC 테스트** — SQL 작성 없이 Postgres 함수 테스트
- **멀티 DB 관리** — 여러 Supabase/Pinecone 연결을 저장하고 전환

---

## 기술 스택

| 항목 | 기술 |
|------|------|
| 프레임워크 | Flutter |
| 상태 관리 | Riverpod |
| 라우팅 | go_router |
| 로컬 저장소 | Hive |
| API 키 보안 | flutter_secure_storage |
| Supabase 클라이언트 | supabase (동적 생성) |
| HTTP 클라이언트 | Dio (Pinecone REST API) |

---

## 시작하기

```bash
# 저장소 클론
git clone https://github.com/sanglimsoft-oss/db-linker.git
cd db-linker

# 의존성 설치
flutter pub get

# 앱 실행
flutter run
```

### 사전 요구 사항

- Flutter 3.x+
- Dart 3.x+
- Supabase 프로젝트 또는 Pinecone 인덱스 (실제 사용 시)

---

## 프로젝트 구조

```
lib/
├── main.dart                 # 앱 진입점 (Hive 초기화)
├── app.dart                  # MaterialApp + GoRouter
├── core/
│   ├── constants/            # 상수
│   ├── l10n/                 # 다국어 지원 (6개 언어)
│   └── theme/                # 테마
├── models/
│   └── db_connection.dart    # DB 연결 모델 + Hive 어댑터
├── services/
│   ├── secure_storage_service.dart     # 보안 API 키 저장
│   ├── connection_repository.dart      # 연결 CRUD
│   ├── supabase_query_service.dart     # 동적 Supabase 클라이언트
│   ├── pinecone_service.dart           # Pinecone REST API
│   ├── embedding_service.dart          # 임베딩 API
│   └── llm_service.dart               # LLM 챗봇 서비스
├── providers/                # Riverpod 프로바이더
├── screens/
│   ├── home/                 # 홈 (연결 목록)
│   ├── connection/           # 연결 추가/상세
│   ├── query/                # Supabase 테이블 뷰, Pinecone 벡터 검색
│   ├── settings/             # 설정 & API 설정
│   └── onboarding/           # 온보딩 플로우
├── widgets/
└── router/
    └── app_router.dart       # 라우트 설정
```

---

## 보안

- API 키는 **flutter_secure_storage**를 통해 OS 수준 암호화 저장소에 보관
  - iOS: Keychain
  - Android: EncryptedSharedPreferences
- 연결 URL 등 비민감 정보만 Hive에 평문 저장
- 모든 외부 통신은 HTTPS 사용
- 분석, 텔레메트리, 데이터 수집 없음

---

## 지원 언어

| 언어 | 코드 |
|------|------|
| English | en |
| 한국어 | ko |
| 中文 | zh |
| Русский | ru |
| Español | es |
| 日本語 | ja |
