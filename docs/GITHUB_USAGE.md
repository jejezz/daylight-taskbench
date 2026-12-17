# GitHub 저장소 사용량 관리 — 설계

상태: **설계만 (구현 전)**. 작성 2026-12-17. 화면·구조의 상위 기준은 [PLAN.md](../PLAN.md)다.

## 1. 목표와 범위

GitHub 저장소가 차지하는 저장 공간을 한눈에 보고, 요금이 걸리는 것부터 정리한다.

**한다**

- 전체 저장소 표: 공개 여부, archive 여부, 마지막 push, Actions artifact·릴리스 asset·Actions 캐시 크기
- 과금 대상과 아닌 것의 구분 표시
- 일괄 정리: artifact 삭제, 최신 N개를 뺀 릴리스 asset 삭제 (목록·크기를 먼저 보여 주고 확인)
- archive / archive 해제, 비공개 → 공개 전환
- 지금 연 폴더의 저장소는 Git & GitHub 칸에서도 크기 확인과 정리

**하지 않는다 (1차)**

- 저장소·릴리스·태그·릴리스 노트 삭제
- 공개 → 비공개 전환
- 캐시 삭제 (크기만 보인다)
- GitHub Packages (artifact와 한도를 공유하지만 따로 다뤄야 한다. 화면에 "Packages는 포함하지 않음"을 적는다)
- 실제 청구 금액 조회 (§2.2)
- github.com 이외의 호스트, 조직 저장소 (§9)

## 2. 과금 규칙 (2026-12-17 GitHub 문서 확인)

### 2.1 표시 분류

| 항목 | 비공개 저장소 | 공개 저장소 | 화면 표시 |
|---|---|---|---|
| Actions artifact | 저장 용량 한도에 잡히고 초과분 과금 ($0.25/GB·월) | 과금 안 함 | 비공개: **과금 대상** / 공개: 무료 |
| 릴리스 asset | 총 용량·대역폭 제한 없음 | 같음 | 과금 안 함 |
| Actions 캐시 | 저장소당 10 GB까지 포함. 한도를 직접 올린 경우에만 초과분 과금 ($0.07/GB·월) | 같음 | 10 GB 이하: 포함분 / 초과: **확인 필요** |

- 릴리스 asset: 문서는 "용량 제한 없음"(파일 하나는 2 GiB 미만, 릴리스당 1000개)까지만 말하고 과금을 따로 언급하지 않는다.
- 공개 저장소의 artifact가 무료라는 것은 "비공개 저장소의 사용량을 한도와 비교한다"는 문장에서 읽은 것이다.
- 1 GB = 2^30 바이트. 포함 용량은 요금제마다 다르므로(Free 500 MB 등) 앱에 넣지 않고 문서 링크를 준다.

### 2.2 사용자에게 반드시 알릴 것

- **삭제해도 이번 결제 주기에 이미 쌓인 양은 청구에 남는다.** 저장 요금은 GB-시간 누적이다. 삭제는 앞으로 쌓이는 것만 멈춘다. GitHub 사용량 화면 반영에는 6~12시간이 걸린다.
- 표의 크기는 **지금 저장돼 있는 양**이지 청구 금액이 아니다. 청구 API(`/users/{user}/settings/billing/usage`)는 필요한 토큰 권한과 저장소별 저장 용량 포함 여부가 문서에 없어 쓰지 않는다. 대신 "GitHub 결제 화면 열기" 링크를 둔다.

## 3. 화면

### 3.1 전체 저장소 화면 — 확장 창, 폴더와 무관

- 앱 바에 **저장 공간** 단추를 둔다. 시작 화면(저장소를 안 연 상태)에서도 보인다.
- 누르면 창이 확장 크기(`WindowMode.expanded`)가 되고 왼쪽 영역에 사용량 화면이 뜬다. 오른쪽 열은 저장소가 열려 있으면 아코디언, 아니면 시작 화면이다.

```
┌──────────────────────────────────────────────────┬──────────────┐
│ 저장 공간              갱신 14:02  [⟳] [✕]       │ 아코디언     │
│ 과금 대상 1.8 GB   |  과금 안 함 6.4 GB          │ (또는        │
│ [전체|비공개|공개|archive] [과금 대상만] [검색]   │  시작 화면)  │
│ ☐ 저장소      공개   push    artifact  asset  캐시│              │
│ ☐ my-app      비공개 3일 전  1.2 GB●  300 MB 2 GB│              │
│ ☐ tool        공개   1년 전  200 MB   4 GB   0   │              │
│ ☐ old 📦      비공개 2년 전  600 MB●  0      0   │              │
│ 2개 선택   [artifact 정리] [asset 정리] [archive]│              │
└──────────────────────────────────────────────────┴──────────────┘
```

- `●` = 과금 대상. 색만으로 구분하지 않고 툴팁·범례에 글자로 적는다. 색은 테마에서 읽는다.
- 기본 정렬: 과금 대상 크기 내림차순. 모든 열은 정렬 가능.
- 행 메뉴: GitHub에서 열기, 상세(artifact·릴리스·캐시 목록), archive/해제, 공개로 전환.
- 왼쪽 영역은 최소 520px이다. 좁으면 `push`, 캐시 열 순으로 접고 상세에서 보인다.
- 사용량 화면을 켜면 탐색기·에디터·터미널은 가려질 뿐 살아 있다(`Offstage`). ✕로 닫으면 원래 배치로 돌아간다.
- 켜짐 상태는 다른 패널처럼 저장하지 않는다 (PLAN.md 결정 23).

### 3.2 Git & GitHub 칸

**원격** 탭에 GitHub 원격이 있으면 카드 하나를 더한다.

```
저장 공간 · owner/my-app (비공개)
artifact 1.2 GB  과금 대상
릴리스 asset 300 MB · 캐시 2 GB
[artifact 정리] [asset 정리]   전체 저장소 보기 ↗
```

- 탭을 열 때 그 저장소만 읽는다. 전체 조회를 하지 않는다.
- 정리 버튼은 전체 화면과 **같은 확인 시트**를 쓴다. 380px에서 동작해야 한다.
- 대상 저장소는 `gh repo set-default` 값, 없으면 `origin`. 카드에 `owner/repo`를 항상 보인다.

### 3.3 gh를 쓸 수 없을 때

gh 없음·로그인 안 됨이면 빈 화면에 이유와 기존 로그인 시트 버튼을 보인다. 인증은 gh만 쓰고 앱은 토큰을 읽거나 저장하지 않는다. gh 기본 로그인의 `repo` 권한으로 아래 호출이 된다.

## 4. 데이터

모두 `gh api`(REST)를 `CommandRunner`로 부른다. 새 HTTP 의존성은 없다.

| 용도 | 호출 |
|---|---|
| 저장소 목록 | `GET /user/repos?affiliation=owner&per_page=100` |
| artifact | `GET /repos/{o}/{r}/actions/artifacts?per_page=100` (`expired`는 합계에서 뺀다) |
| 캐시 합계 | `GET /repos/{o}/{r}/actions/cache/usage` |
| 릴리스·asset | `GET /repos/{o}/{r}/releases?per_page=100` (asset `id`·`size` 포함) |
| artifact 삭제 | `DELETE /repos/{o}/{r}/actions/artifacts/{id}` |
| asset 삭제 | `DELETE /repos/{o}/{r}/releases/assets/{id}` |
| archive·공개 | `PATCH /repos/{o}/{r}` (`archived`, `private`) |

- 페이지: `--paginate --jq '.artifacts[] | {…}'`처럼 한 줄에 객체 하나(NDJSON)로 받는다.
- 호출 수: 저장소당 최소 3회. 100개면 약 300회로 시간당 한도 5000회 안이다.
- 동시 읽기는 4개까지. 표는 저장소 목록을 먼저 그리고 행을 채워 간다. 중간에 취소할 수 있다.
- 읽지 못한 값은 `0`이 아니라 `—`와 이유를 보인다. 합계에는 "N개 저장소 제외"를 적는다.
- 한도 초과(403/429)면 남은 조회를 멈추고 다시 시도할 수 있는 시각을 알린다.
- 결과는 메모리에 보관하고 갱신 시각을 보인다. 앱을 끄면 버린다. 자동 새로 고침은 없다.
- 삭제·변경은 **하나씩**, 사이에 1초를 두고 부르며 명령 로그에 남긴다 (읽기는 `quiet`).

## 5. 정리

### 5.1 공통 흐름

1. 대상 저장소와 옵션을 고른다.
2. **계획을 만든다**: 그 시점에 다시 조회해 지울 항목의 `id`·이름·크기를 확정한다.
3. **확인 시트**: 저장소별 묶음, 항목별 체크 해제 가능, 합계 크기와 그중 과금 대상 크기, §2.2 문구, "되돌릴 수 없습니다".
4. 실행: **계획에 있는 id만** 지운다. 실행 중에 새로 생긴 것은 건드리지 않는다. 진행률과 중단 버튼.
5. 결과: 성공·실패·이미 없음(404) 수를 보이고 해당 저장소를 다시 읽는다. 실패 항목은 이유와 함께 남긴다.

### 5.2 artifact

- 옵션: 전부(기본) / N일보다 오래된 것.
- 만료된 것은 대상에서 뺀다.
- 실행 중·대기 중인 워크플로 run의 artifact는 뺀다 (뒤 job이 내려받을 수 있다).

### 5.3 릴리스 asset

- "최신 N개 릴리스의 asset은 남긴다". 기본 N=3, 최소 1.
- 순서는 `published_at` 내림차순. 프리릴리스도 센다.
- GitHub가 "Latest"로 표시한 릴리스는 N 밖이어도 남긴다.
- 초안 릴리스는 세지도 지우지도 않는다 (이 앱의 로컬 패키징은 초안에 올린다).
- **지우는 것은 asset 엔드포인트뿐이다.** 릴리스·태그·노트를 지우는 호출은 이 기능의 코드에 없어야 한다.
- 확인 시트 경고: 옛 버전 다운로드 링크(README, 패키지 관리자 매니페스트, 업데이트 피드)가 깨진다.
- GitHub가 자동으로 만드는 소스 zip/tar.gz는 asset이 아니라 남는다.

## 6. 저장소 설정 변경

### 6.1 archive / 해제

- 여러 저장소를 한 번에 할 수 있다. 대상 목록을 보여 주고 확인받는다.
- archive하면 릴리스를 포함해 읽기 전용이 된다. 확인 창에 "정리할 것이 있으면 먼저 정리하세요"를 적고, 그 저장소에 남은 크기를 보인다.

### 6.2 archive된 저장소 정리

- asset 삭제는 해제해야 한다. artifact·캐시를 archive 상태에서 지울 수 있는지는 문서에 없다. **구현 때 시험 저장소로 확인한다.**
- 자동으로 해제하지 않는다. "해제 → 정리 → 다시 archive"를 확인 창에 명시하고 동의를 받는다.
- 중단·실패해도 다시 archive한다. 앱이 도중에 꺼질 수 있으므로 해제한 저장소 이름을 설정에 적어 두고, 다음에 화면을 열 때 "다시 archive할까요?"를 묻는다.

### 6.3 비공개 → 공개 (별도 확인)

- **한 번에 한 저장소.** 일괄 선택 메뉴에는 넣지 않는다.
- 전용 확인 창: 다음 결과를 나열하고, 저장소 이름을 직접 입력해야 버튼이 켜진다.
  - 코드와 전체 커밋 기록을 누구나 보고 fork할 수 있다 (과거에 커밋한 키·비밀번호 포함)
  - Actions 실행 기록과 로그가 공개된다
  - push 규칙 세트가 꺼진다
  - star·watcher가 지워진다
  - 비공개 fork는 분리되어 비공개 저장소로 남는다
- 다시 비공개로 돌려도 이미 복제된 것은 회수할 수 없다고 적는다.

## 7. 구조

Git & GitHub 칸과 전체 화면이 같이 쓰므로 칸 밖에 둔다.

```
lib/github_usage/
  usage_api.dart       gh api 호출과 응답 해석 (화면 없음)
  usage_models.dart    RepoUsage, Artifact, Asset, 과금 분류
  usage_store.dart     조회·보관·진행 상태 (전체 화면과 칸이 공유)
  cleanup_plan.dart    계획 만들기(순수 함수)와 실행
  ui/usage_view.dart   전체 화면
  ui/usage_card.dart   원격 탭 카드
  ui/cleanup_sheet.dart, ui/visibility_dialog.dart
```

기존 코드에서 바뀌는 곳

- `PanelLayout`: `usage` 켜짐 추가, `expanded`·`windowMode`에 반영. `toggleAll`은 끌 때 함께 끈다.
- `TaskbenchShell`: 저장소를 안 연 상태에서도 왼쪽 영역을 둘 수 있게 배치를 고친다 (지금은 패널이 열린 저장소에만 있다). **이 설계에서 셸 변경이 가장 크다.**
- `WorkspaceBar`: 저장 공간 단추.
- `remotes_tab.dart`: 카드 한 줄 추가.
- 문구는 ARB(ko·en), 접두어 `usage`.

## 8. 시험과 구현 단계

**시험** (가짜 `CommandRunner`로, 네트워크 없이)

- 과금 분류: 공개/비공개 × artifact/asset/캐시
- 페이지 여러 개, 일부 저장소 조회 실패, 한도 초과
- 계획: 최신 N개·Latest·초안 보존, 실행 중 run 제외
- 실행: 계획 밖 id를 부르지 않음, 404 처리, 중단, 다시 archive
- **삭제 호출 목록에 릴리스·태그·저장소 삭제가 없음**
- 공개 전환: 이름이 틀리면 버튼 꺼짐
- 위젯: 380px 확인 시트, 확장 창 표, 저장소 없이 열기

**단계**

| 단계 | 내용 | 끝나면 시험할 수 있는 것 |
|---|---|---|
| U1 | 조회·모델·저장소(`store`), 원격 탭 카드(읽기) | 지금 저장소의 크기 |
| U2 | 확장 창 전체 표 (폴더 없이 열기 포함) | 전체 현황 |
| U3 | 정리 계획·확인 시트·실행 (칸·표 공용) | 삭제 |
| U4 | archive/해제, 공개 전환 | 설정 변경 |

삭제와 설정 변경의 실기 시험은 **버려도 되는 시험 저장소**에서 한다.

## 9. 정할 것

| 질문 | 제안 (답이 없으면 이대로) |
|---|---|
| 조직 저장소도 표에 넣을까 | 1차는 내 저장소만. 조직은 요금 주체가 달라 합계를 따로 내야 한다 |
| 캐시 삭제도 넣을까 | 1차는 표시만. 10 GB 안에서는 요금이 없고 GitHub가 알아서 밀어낸다 |
| 공개 → 비공개도 넣을까 | 넣지 않는다 (요청 범위 밖) |

## 근거

- [Actions 과금](https://docs.github.com/en/billing/concepts/product-billing/github-actions)
- [릴리스 한도](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases)
- [artifact API](https://docs.github.com/en/rest/actions/artifacts) · [캐시 API](https://docs.github.com/en/rest/actions/cache) · [asset API](https://docs.github.com/en/rest/releases/assets)
- [archive](https://docs.github.com/en/repositories/archiving-a-github-repository/archiving-repositories) · [공개 범위 변경](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/managing-repository-settings/setting-repository-visibility)
