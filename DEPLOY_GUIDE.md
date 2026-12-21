# 🚀 피클뮤즈 초대장 — Supabase 실시간 연동 배포 가이드

이 폴더(`deploy_supabase`)는 **Supabase 무료 DB와 연결되는 완성본**이에요.
아래 3단계만 따라 하면 **약 5분, 비용 0원, 카드 등록 없이** `https://내이름.pages.dev` 주소로 공개할 수 있어요.

> 💡 `config.js`를 아직 비워 뒀다면 앱은 자동으로 **데모 모드**(이 브라우저에만 저장)로 동작해요.
> 상단에 노란 배지 `데모 모드 — Supabase 키 입력 시 실시간 공유` 가 보이면 아직 키를 안 넣은 상태예요.

---

## 📁 폴더 구성

| 파일 | 무슨 파일인가요? |
|---|---|
| `index.html` | 앱 본체 (디자인·기능 전부 포함, 외부 라이브러리 0개라 초경량) |
| `config.js` | **이 파일의 두 줄만 바꾸면 실시간 모드로 전환** |
| `supabase_schema.sql` | Supabase에서 한 번 실행할 데이터베이스 설계도(표 + 보안 + 함수) |
| `DEPLOY_GUIDE.md` | 지금 보고 있는 이 설명서 |
| `preview_supabase_desktop.png` | 실시간 연결 상태일 때의 PC 화면 미리보기 |

---

## 1단계) Supabase 프로젝트 만들고 설계도 실행 (약 2분)

### 1-1. 가입 & 프로젝트 생성
1. [supabase.com](https://supabase.com) 접속 → **Start your project** → Google·GitHub 계정 또는 이메일로 무료 가입해요.
2. **New project** 클릭하고 아래처럼 입력해요.
   - **Project name**: `pickle-muse-invite` (아무 이름이나 괜찮아요)
   - **Database Password**: 자동으로 만든 비밀번호를 그대로 둬도 돼요. (이 비밀번호는 앱에서 쓰지 않아요. 메모해 두면 나중에 관리할 때 편해요.)
   - **Region**: `Northeast Asia (Tokyo)` 또는 목록에 `Seoul` 이 있으면 Seoul
3. **Create new project** → 1~2분 기다리면 프로젝트가 만들어져요.

### 1-2. 설계도(SQL) 한 번에 실행
1. 프로젝트 왼쪽 메뉴에서 **SQL Editor** 클릭 → **New query** 클릭.
2. 이 폴더의 **`supabase_schema.sql` 파일을 메모장으로 열어 내용을 통째로 복사** → SQL Editor에 붙여넣어요.
3. 오른쪽 아래 **Run** 버튼 한 번 클릭!
4. 아래쪽에 **`Success. No rows returned`** 가 나오면 끝이에요. ✅
   - (이 SQL은 여러 번 다시 Run 해도 안전하게 만들어 뒀어요.)

### 1-3. 주소(URL)와 공개 키(anon key) 복사
1. 왼쪽 아래 **톱니바퀴(Project Settings)** → **API** (또는 **Data API / API Keys**) 메뉴로 이동해요.
2. 아래 두 가지를 각각 복사해 메모장에 잠깐 붙여 둬요.
   - **Project URL** → `https://abcdefghijklmnop.supabase.co` 처럼 생긴 주소
   - **anon public** 키 → `eyJhbGciOiJIUzI1NiIs…` 처럼 아주 긴 영문·숫자 문자열

> ⚠️ **꼭 anon public 키만** 쓰세요. `service_role`(secret) 키는 절대 `config.js`에 넣지 마세요. 그 키는 모든 권한을 가진 관리자 열쇠예요.
> (anon public 키는 원래 웹페이지에 공개돼도 되도록 만든 키예요. 보안은 2단계에서 실행한 SQL이 책임져요.)

---

## 2단계) `config.js`에 두 줄 붙여넣기 (약 1분)

1. 폴더의 **`config.js`** 파일을 마우스 오른쪽 → **연결 프로그램 → 메모장** (Mac은 텍스트 편집기)으로 열어요.
2. 아래 두 줄의 **따옴표 안에만** 1-3에서 복사한 값을 붙여넣어요.

```js
window.SUPABASE_URL = "https://abcdefghijklmnop.supabase.co";
window.SUPABASE_ANON_KEY = "eyJhbGciOiJIUzI1NiIs……아주 긴 anon public 키……";
```

3. **저장(Ctrl+S)** 할 때 주의할 점
   - 파일 이름이 `config.js` 그대로여야 해요. (`config.js.txt` ❌)
   - 메모장 저장 창에서 **파일 형식: 모든 파일** 로 바꾸고 저장하면 확실해요.
   - 인코딩은 **UTF-8** 그대로 두세요.

### 미리 확인해 보기 (선택)
이 폴더의 **`index.html`을 크롬/엣지로 두 번 클릭**해서 열어 보세요.
상단 배지가 초록색 **`실시간 연결됨`** 으로 바뀌고 오른쪽에 **`새로고침`** 버튼이 생기면 키를 잘 넣은 거예요.
(노란 **`데모 모드`** 그대로면 → 5단계의 "문제 해결"을 봐 주세요.)

---

## 3단계) Cloudflare Pages에 드래그 앤 드롭 배포 (약 2분)

1. [dash.cloudflare.com](https://dash.cloudflare.com) → 무료 가입/로그인.
2. 왼쪽 메뉴 **Workers & Pages** (또는 **Compute (Workers)** → **Workers & Pages**) → **Create** → **Pages** 탭 → **Upload assets** (직접 업로드 / 드래그 앤 드롭) 클릭.
3. **프로젝트 이름** 입력 (예: `pickle-muse-invite`) → 이 주소의 앞부분이돼요.
4. 화면 가운데 점선 상자에 **`deploy_supabase` 폴더를 통째로 끌어다 놓아요.**
   - 폴더째 끌어다 놓기가 안 되면, 폴더를 열고 안의 파일(`index.html`, `config.js`, `supabase_schema.sql`, `DEPLOY_GUIDE.md` 등)을 **모두 선택해** 끌어다 놓아도 돼요. (미리보기 이미지 파일은 올려도 안 올려도 괜찮아요.)
5. **Deploy site** 클릭 → 잠시 뒤 **`https://프로젝트이름.pages.dev`** 주소가 나와요. 🎉

> 📌 **나중에 `config.js` 내용을 고치면** Cloudflare Pages 화면에서 **Create new deployment**로 폴더를 다시 올려야 사이트에 반영돼요. (로컬 파일만 바꾸면 사이트는 그대로예요.)

---

## ✅ 4단계) 잘 됐는지 확인 체크리스트

1. `https://프로젝트이름.pages.dev` 를 열면 상단에 **초록색 `실시간 연결됨`** 배지가 보여요.
2. **`초대장 올리기`** → 피클/뮤즈 또는 확장 카테고리로 초대장 1개를 올려요. → 카드가 바로 나타나고 상단에 **`내가 올린 글`** 표시.
3. **휴대폰에서 같은 주소를 열면** 그 초대장이 똑같이 보여요. (최대 30초 안에 자동 반영, **`새로고침`** 버튼을 누르면 즉시)
4. 다른 카드에서 **`👍 작동해요`** → 숫자가 올라가고, 남은 수량이 있으면 1개 줄어요. 0이 되면 **`한도 소진`** 뱃지.
5. **`마감됐어요`** 를 서로 다른 기기에서 3번 누르면 **`마감 의심`** 뱃지가 자동으로 붙어요.
6. **수정 / 마감하기 / 삭제** → 4자리 비밀번호를 넣으면 처리돼요. (내가 올린 글은 이 브라우저에서 비밀번호를 자동으로 기억해요.)
7. 휴대폰 번호(`010-…`)나 `카지노·토토·먹튀` 같은 금칙어가 들어가면 등록이 막혀요.

---

## 🔧 5단계) 문제 해결 (자주 겪는 것)

| 증상 | 원인 | 해결 |
|---|---|---|
| 상단이 노란 **`데모 모드`** 그대로 | `config.js`에 값이 안 들어갔거나 저장이 안 됨 | `config.js`를 메모장으로 열어 따옴표 안에 값이 들어갔는지, 파일명이 `config.js.txt`가 아닌지 확인 → 고쳤으면 Cloudflare에 **다시 업로드** |
| 노란 배지 아래에 `SUPABASE_ANON_KEY 값을 확인해 주세요` | URL만 넣고 키를 안 넣음 | 1-3의 anon public 키를 복사해 넣기 |
| 빨간 **`연결 오류`** + `권한 오류예요. anon key를 다시 확인해 주세요` | anon 키를 잘못 복사(앞뒤 공백·따옴표 포함 등) | 키를 다시 복사 → `config.js` 저장 → 재배포 |
| `Supabase에서 요청한 주소를 찾지 못했어요` | URL 오타 또는 SQL 미실행 | `SUPABASE_URL`이 `https://…supabase.co` 인지 확인, SQL Editor에서 `supabase_schema.sql` Run 했는지 확인 |
| `응답 형식이 올바르지 않아요` / 목록이 안 불러와짐 | SQL을 아직 실행하지 않음 | 1-2단계의 `supabase_schema.sql` Run |
| 처음 열었는데 카드가 0개 | 정상! 실시간 DB는 빈 상태로 시작 | `초대장 올리기`로 첫 글을 올려 보세요 (샘플 10건은 데모 모드에만 있어요) |
| 며칠 안 들어갔더니 연결 오류 | Supabase 무료 프로젝트는 오래 접속이 없으면 잠시 멈춤 | supabase.com 대시보드에서 프로젝트 **Restore / Unpause** 클릭하면 바로 살아나요 |
| 비밀번호가 맞지 않아요 | 글 올릴 때 정한 4자리와 다름 | 본인 글이면 이 브라우저에선 자동 입력돼요. 기기를 바꿨다면 올릴 때 정한 4자리를 입력 |

---

## 🔐 보안은 어떻게 되어 있나요? (SQL이 해 주는 일)

- **비밀번호 원문은 저장하지 않아요.** `pgcrypto`의 SHA-256 해시(`pw_hash`)로만 저장하고, 수정·마감·삭제는 서버 함수(RPC)가 해시를 비교한 뒤에만 실행해요.
- **`pw_hash`는 절대 화면으로 나가지 않아요.** 프론트엔드는 `pw_hash`를 뺀 공개 뷰(`invites_public`)만 읽고, 원본 테이블(`invites`)은 행 수준 보안(RLS)으로 브라우저에서 직접 접근할 수 없어요.
- **등록·수정·마감·삭제·신고는 모두 서버 함수(RPC)로만** 가능하고, 서버가 금칙어·전화번호·링크 형식·길이를 한 번 더 검사해요. (브라우저 검사를 우회해도 서버가 막아요.)
- **같은 기기 중복 신고 방지**: 브라우저마다 만든 `client_id`로 `invite_events`에 한 번만 기록돼서, 같은 기기에서 `작동해요`/`마감됐어요`를 두 번 누를 수 없어요.
- 4자리 비밀번호는 "가벼운 보호"용이에요. 공개 게시판에 아주 민감한 내용은 올리지 마세요.
- 악용이 늘어나면 Cloudflare **Turnstile**(무료 캡차)이나 Supabase Edge Function 속도 제한을 추가하는 걸 추천해요.

---

## 💡 운영 팁

### 자동 갱신 주기 바꾸기
지금은 **30초마다 자동 갱신 + 수동 `새로고침` 버튼**이에요. 더 자주 보고 싶으면 `index.html`에서 아래 줄의 숫자(밀리초)를 바꾸면 돼요.

```js
var AUTO_REFRESH_MS = 30000;   // 예: 10000 → 10초마다
```

### Supabase Realtime(즉시 반영)을 쓰고 싶다면
- 이 패키지는 CDN 장애·로딩 지연 없이 안정적으로 돌아가도록 **주기적 갱신(polling)** 방식을 골랐어요.
- Supabase Realtime은 테이블만 지원하고 뷰(`invites_public`)는 지원하지 않아요. Realtime을 켜려면 `invites` 테이블의 SELECT를 열어야 하는데 그러면 `pw_hash`까지 구독될 수 있어서 **지금 구조에선 권장하지 않아요.** 꼭 필요하면 `pw_hash`를 별도 테이블로 분리한 뒤 Realtime을 붙이는 걸 추천해요.

### 오래된 글 자동 정리 (선택)
Supabase SQL Editor에서 하루 한 번 돌리면(또는 Cron으로 예약) 30일 지난 마감/만료 글을 정리할 수 있어요.

```sql
delete from public.invites
 where created_at < now() - interval '30 days'
   and (is_closed
        or (expires_at is not null and expires_at < current_date)
        or report_count >= 3);
```

### 무료 한도는 충분한가요?
- Supabase 무료: 프로젝트 2개, DB 500MB, API 요청 충분 (게시판 용도로는 아주 넉넉해요)
- Cloudflare Pages 무료: 정적 파일 무제한 트래픽, 월 500회 배포 — 커뮤니티 보드에 충분해요.
