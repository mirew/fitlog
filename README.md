# 핏로그 (FITLOG)

세트는 체크로, 회복은 색으로. 둘이 쓰는 헬스 기록 앱입니다.
GitHub Pages(화면) + Supabase(로그인·DB)로 동작하는 PWA라서, 안드로이드에서 "앱 설치"를 하면 홈 화면과 앱 목록에 아이콘이 생깁니다.

## 구성

| 파일 | 내용 |
|---|---|
| `index.html` | 앱 전체 (화면, 운동 91개 데이터, 근육 지도·자세 그림, Supabase 연동) |
| `config.js` | Supabase 프로젝트 주소와 공개 키 |
| `manifest.webmanifest`, `icons/` | 앱 이름·아이콘 (설치용) |
| `sw.js` | 서비스 워커 — 앱 화면을 캐시해 오프라인에서도 열림 |
| `vendor/supabase.js` | Supabase JS 2.119.1 (CDN 없이 같이 배포) |
| `supabase/schema.sql` | DB 테이블과 보안 규칙(RLS) |

Supabase 프로젝트 `fitlog`(mirew 조직, 서울 리전)에는 `schema.sql`이 이미 적용돼 있습니다.

## 데이터와 보안

- 테이블: `profiles`(이름·가족 코드·신체 정보·즐겨찾기), `logs`(운동 기록), `routines`(루틴)
- 가족 코드(`household`)가 같은 사람끼리만 서로의 기록을 읽을 수 있고, 수정·삭제는 본인 것만 됩니다.
- 로그인하지 않은 요청(anon)은 어떤 테이블에도 접근할 수 없습니다.
- `config.js`의 키는 공개용(publishable) 키라 저장소에 올라가도 괜찮습니다. 비밀 키(service_role)는 어디에도 넣지 마세요.

## 배포 순서

### 1. GitHub 저장소 만들고 올리기
1. GitHub(mirew)에서 새 저장소 `fitlog`를 **Public**으로 만듭니다. (무료 계정의 GitHub Pages는 공개 저장소에서만 됩니다)
2. 이 폴더 내용을 그대로 올립니다.
   ```bash
   cd fitlog-pwa
   git remote add origin https://github.com/mirew/fitlog.git
   git push -u origin main
   ```
   또는 GitHub 웹에서 "Add file → Upload files"로 폴더 안 파일들을 끌어다 놓아도 됩니다(`.nojekyll` 포함).

### 2. GitHub Pages 켜기
저장소 **Settings → Pages → Build and deployment**에서 Source를 **GitHub Actions**로 고릅니다.
main에 push할 때마다 `.github/workflows/pages.yml`이 자동으로 배포하고, 1~2분 뒤 `https://mirew.github.io/fitlog/`에 반영됩니다.

### 3. Supabase 로그인 주소 설정 (꼭 해야 함)
Supabase 대시보드 → fitlog 프로젝트 → **Authentication → URL Configuration**
- **Site URL**: `https://mirew.github.io/fitlog/`
- **Redirect URLs**에 추가: `https://mirew.github.io/fitlog/**`

이걸 안 하면 회원가입 확인 메일·비밀번호 재설정 메일의 링크가 엉뚱한 주소(localhost)로 갑니다.

### 4. 가입하고 가족 묶기
1. 폰 크롬에서 `https://mirew.github.io/fitlog/`를 열고 **회원가입** → 메일의 확인 링크를 누릅니다.
2. 로그인 후 이름을 적고 **새 가족 만들기**.
3. **내 정보 → 가족 초대 코드 → 복사**해서 와이프에게 보냅니다.
4. 와이프도 회원가입 → 로그인 → **초대 코드로 참여**에 코드를 붙여 넣습니다.

### 5. 앱으로 설치
크롬 메뉴(⋮) → **홈 화면에 추가 → 설치**, 또는 앱 안의 **내 정보 → 휴대폰에 앱으로 설치**.
설치하면 주소창 없이 열리고 앱 목록에도 핏로그가 생깁니다.

### 6. (권장) 두 사람 가입이 끝나면 회원가입 막기
Supabase → **Authentication → Sign In / Providers**에서 **Allow new users to sign up**을 끕니다.
가족 코드 없이는 남의 기록을 볼 수 없지만, 아예 가입을 막아 두면 더 안전합니다.

## 예전 핏로그(Claude 아티팩트)에서 데이터 옮기기
1. 예전 핏로그 → **내 정보 → 전체 백업 (JSON)** (파일 받기가 안 되면 **JSON 복사하기** 후 메모장에 붙여 `.json`으로 저장)
2. 새 핏로그 → **내 정보 → 백업 가져오기 (JSON)** 에서 그 파일을 고릅니다.
   운동 기록·루틴·즐겨찾기·신체 정보가 들어오고, 같은 시각의 기록은 중복으로 넣지 않습니다.

## 오프라인
- 앱 화면은 서비스 워커가 캐시해서 신호가 약한 헬스장에서도 열립니다.
- 마지막으로 받은 기록을 보여주고, 오프라인에서 끝낸 운동은 기기에 보관했다가 연결되면 자동으로 올립니다.
- 진행 중인 운동(세트 입력)은 항상 기기에 저장되어 앱을 닫아도 남습니다.

## 업데이트할 때
`index.html` 등을 고쳐 push하면 GitHub Pages가 다시 배포합니다.
화면 파일은 "새 버전 우선"으로 받아오지만, 아이콘이나 `vendor/` 파일을 바꿨다면 `sw.js`의 `VERSION` 값을 올려 주세요(예: `fitlog-v2`).
