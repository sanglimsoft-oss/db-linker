<p align="center">
  <img src="assets/images/app_logo.png" width="120" alt="DB Linker Logo" />
</p>

<h1 align="center">DB Linker</h1>

<p align="center">
  <strong>Connect your databases. Query from your device. No server required.</strong>
</p>

<p align="center">
  <a href="README.md">English</a> · <a href="README_zh.md">中文</a> · <a href="README_ru.md">Русский</a> · <a href="README_es.md">Español</a> · <a href="README_ja.md">日本語</a>
</p>

DB Linker는 상림소프트가 공개한 iOS·Android 앱입니다. 기기에서 **Supabase** 프로젝트와 **Pinecone** 인덱스에 바로 연결합니다.
중간 서버도, 로그인도, 데이터 수집도 없습니다.

## 기능

- **연결**: Supabase(Project URL + anon key), Pinecone(Index Host + API key). 폴더 분류와 연결 확인
- **Supabase 테이블**: 테이블·열 찾기, 페이지 넘기기, 필터·정렬, 스키마 보기, 행 추가·수정·삭제
- **차트**: 결과의 숫자 열을 막대 차트로
- **내보내기**: 결과를 CSV·Markdown 으로
- **RPC**: 입력 양식을 만들어 Postgres 함수 실행
- **셸**: psql 모양의 화면에서 `\dt`, `\d`, `\df`, `\x`, `\conninfo`, 간단한 `SELECT`(`AND` 로 잇는 `WHERE`,
  `ORDER BY`, `LIMIT`, `OFFSET`)와 `rpc` 호출. 전체 SQL 을 지원하지는 않습니다.
- **Pinecone**: 인덱스 통계, 네임스페이스, 메타데이터 필터를 쓰는 벡터 유사도 검색
- **임베딩 API**(선택): OpenAI 호환 또는 Hugging Face 주소로 글을 벡터로 바꿔 검색
- 6개 언어(English, 한국어, 中文, Русский, Español, 日本語), 라이트·다크

## 보안

- API 키는 `flutter_secure_storage`(iOS Keychain, Android 암호화 저장소)에 둡니다
- 저장한 연결과 셸 기록은 기기 안에서 암호화합니다
- `http://` 주소는 `https://` 로 바꿉니다
- 앱은 직접 설정한 서비스에만 접속합니다

## 구성

- `lib/screens` - 홈·연결·쿼리·셸·설정·처음 안내 화면
- `lib/services` - Supabase, Pinecone, 임베딩, 셸 명령, 로컬 저장
- `lib/providers` - Riverpod 상태
- `lib/core` - 테마, 문구, 공용 위젯
- 화면 모양과 설정 정보 줄: [sanglimsoft_design](https://github.com/sanglimsoft-oss/design)

## 빌드

Flutter 3.47 이상이 필요합니다. iOS 기기에서 실행하려면 Xcode 에서 자신의 팀을 고르세요.

```sh
git clone https://github.com/sanglimsoft-oss/db-linker.git
cd db-linker
flutter pub get
flutter run
flutter test
```

## 라이선스

MIT. `LICENSE` 를 보세요.
