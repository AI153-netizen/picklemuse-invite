# 피클뮤즈 초대장

**피클(Pickle)** · **뮤즈(Muse)** 유저들이 초대 링크와 코드를 편하게 올리고 나누는 공개 커뮤니티 보드입니다.
먼저 가져간 사람이 **'마감됐어요'**를 눌러 헛걸음을 줄이고, **'작동해요 👍'**를 누르면 남은 수량이 자동으로 줄어듭니다.

- **공개 주소 (GitHub Pages)**: https://ai153-netizen.github.io/picklemuse-invite/
- **저장소**: https://github.com/AI153-netizen/picklemuse-invite

## 구성 파일

| 파일 | 설명 |
|---|---|
| `index.html` | 앱 본체 (디자인·기능 전부 포함, 외부 라이브러리 0개) |
| `config.js` | Supabase URL·anon public 키를 넣는 설정 파일 (비워 두면 **데모 모드**) |
| `supabase_schema.sql` | Supabase SQL Editor에서 한 번 실행할 데이터베이스 설계도 (표·보안·함수) |
| `DEPLOY_GUIDE.md` | Supabase 실시간 연동 배포 가이드 (자세한 단계별 설명) |
| `README.md` | 이 문서 |

## 현재 상태 — 데모 모드

지금 `config.js`의 `SUPABASE_URL`과 `SUPABASE_ANON_KEY`가 비어 있어서, 사이트는 **데모 모드**로 동작합니다.
데모 모드에서는 초대장이 **각자의 브라우저(localStorage)**에만 저장되고, 샘플 카드 10건이 기본으로 보입니다. (샘플 비밀번호 `1234`)

화면 상단에 노란 배지 `데모 모드 — Supabase 키 입력 시 실시간 공유`가 보이면 아직 데모 모드입니다.

## 데모 모드 → Supabase 실시간 모드 연결 방법

1. [supabase.com](https://supabase.com)에서 무료 프로젝트를 만듭니다. (Region: Northeast Asia (Tokyo) 또는 Seoul)
2. 프로젝트의 **SQL Editor → New query**에 `supabase_schema.sql` 내용을 통째로 붙여넣고 **Run**을 누릅니다. (`Success. No rows returned`가 나오면 완료)
3. **Project Settings → API**에서 **Project URL**과 **anon public** 키를 복사합니다.
   - ⚠️ `service_role`(secret) 키는 절대 넣지 마세요. **anon public** 키만 사용합니다.
4. `config.js`의 두 줄에 복사한 값을 따옴표 안에 붙여넣습니다.

   ```js
   window.SUPABASE_URL = "https://내프로젝트.supabase.co";
   window.SUPABASE_ANON_KEY = "eyJhbGciOiJIUzI1NiIs……anon public 키……";
   ```

5. 이 저장소에 변경을 커밋·푸시하면 GitHub Pages에 자동 반영됩니다. (1~2분)
6. 사이트를 열었을 때 상단 배지가 초록색 **`실시간 연결됨`**으로 바뀌면 완료입니다. (`새로고침` 버튼도 함께 나타납니다.)

단계별 자세한 설명과 문제 해결표는 [`DEPLOY_GUIDE.md`](DEPLOY_GUIDE.md)를 참고하세요.
