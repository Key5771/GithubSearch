# 04. 검색 화면 3단계: Presentation (ViewModel·날짜 표시)

- 날짜: 2026-12-08 ~ 2026-12-09
- 도구: Claude Code (Claude Opus 5.5), 스킬 `/step-tests`, `/prompt-log`, 서브에이전트 `implementation-reviewer`
- 관련 이슈·PR: [#11](https://github.com/Key5771/GithubSearch/issues/11), [#12](https://github.com/Key5771/GithubSearch/pull/12)

## 목적

[search-screen-plan.md](../plans/search-screen-plan.md) 10절 3단계(`SearchMode`, `SearchViewModel`, `SearchDateText`)를 진행했다.
AI에게 인수조건(AC)과 계획 8절에 맞는 실패하는 테스트를 쓰게 하고, ViewModel 형태 변경에 맞춘 테스트·문서 수정과 구현 검토·독립 평가에도 AI를 썼다.

## 프롬프트

테스트 작성:

> /step-tests 3

ViewModel 형태 변경(State/Action 형태로 직접 고친 코드를 보여 주며):

> SearchViewModel의 형태를 확인해주세요. 다음과 같은 형태로 진행하려고 합니다. 테스트 코드 및 문서 수정이 필요할 것으로 보여요.  
> 플랜 문서는 수정이 필요합니다.

구현 검토와 평가:

> 테스트 그린 되도록 구현 완료했습니다. 코드 리뷰 진행해주세요.  
> SearchDateTextTests도 통과했습니다. 해당 내용도 리뷰 진행해주세요.  
> "swift ui"로 검색하면 "swift ui"가 최근 검색어로 등록되어야 하는 것 같은데 해당 테스트 케이스는 이 케이스를 포함하지 못할 것 같습니다.  
> 테스트 전부 통과했습니다. 3단계 다시 리뷰  

마무리:

> PR 초안 알려주세요.  
> 이슈는 #11입니다.  
> search-screen-plan.md 3단계 완료 처리해주세요.  
> search-screen-ac.md도 완료 표시해주세요.  
> /prompt-log [https://github.com/Key5771/GithubSearch/pull/12](https://github.com/Key5771/GithubSearch/pull/12) PR도 생성 완료했습니다.

## AI 결과 요약

- **테스트 작성** (`/step-tests 3`)
  - 계약 선언: `SearchMode`, `SearchSubmission`
  - 껍데기: `SearchViewModel`(처음에는 계획대로 `@Observable` + 메서드 형태), `SearchDateText`
  - 테스트 더블: [FakeRecentSearchUseCase.swift](../../GithubSearchTests/TestDoubles/FakeRecentSearchUseCase.swift). 호출을 기록하고, ViewModel이 UseCase가 돌려준 값을 반영하는지만 비교한다.
  - 테스트: [SearchViewModelTests.swift](../../GithubSearchTests/Presentation/SearchViewModelTests.swift) 21개, [SearchDateTextTests.swift](../../GithubSearchTests/Presentation/SearchDateTextTests.swift) 2개
  - 3단계 AC 19행과 계획 8절 Presentation 항목을 옮겼다.
  - 기본값 `.recent`만으로 통과하는 약한 테스트가 생기지 않게, Given을 `#require`로 먼저 확인했다.
  - 시작할 때 현재 브랜치가 `main`이라고 알리고 `feature/search-presentation`을 제안했다.
  - 테스트는 실행하지 않고 `build-for-testing`만 확인했다.
- **ViewModel 형태 변경 검토**
  - 사용자가 `State` + `Action`(`send`) + `@Published` 형태로 바꾼 코드를 검토했다. 지적한 것:
    - 🔴 검색창 입력 Action이 없음 → `.queryChanged(String)` 추가
    - 🔴 빈 `case`는 컴파일되지 않음 → `break` 추가
    - 🟡 `ObservableObject` 채택 누락
  - 이에 맞춰 껍데기를 고치고, 테스트 21개를 `send`/`state` API로 바꿨다. 검증 내용은 그대로다.
  - 요청에 따라 계획 2·6·8절을 고쳤다: 선언 교체, 사용자 동작 표에 Action 열 추가, 상태 관리 결정 행 추가.
  - `@Observable`과 `ObservableObject`의 차이(다시 그리는 범위)와, 짝 문서 `SearchResultViewModel`도 맞출지 결정이 필요하다는 점을 알렸다.
- **1차 리뷰와 평가**
  - 사용자가 "테스트 그린"이라고 했을 때, `SearchDateText`가 아직 껍데기라 날짜 테스트 2개는 통과할 수 없다고 먼저 짚었다.
  - `implementation-reviewer` 1차 판정은 "수정 필요"였다. 지적한 🔴 3건:
    - `SearchDateText` 미구현
    - `.queryChanged`가 입력 시점에 공백을 지워, 띄어쓰기가 있는 검색어를 입력할 수 없음
    - `State`에 계획에 없는 `id` 필드
  - 이어서 사용자가 구현한 `SearchDateText`를 리뷰했다. 그레고리력·`en_US_POSIX` 고정, 포매터 한 번만 설정, `private` 처리를 제안했다.
- **띄어쓰기 테스트**
  - AI는 처음에 "입력값을 그대로 보관하는지"만 보는 테스트를 제안했다.
  - 사용자 지적을 받아, TextField처럼 `state.query + 글자`를 한 글자씩 보내 `"swift ui"`를 제출하는 테스트로 바꿨다. 입력 시점에 공백을 지우는 구현이면 `"swiftui"`가 되어 실패한다.
- **리뷰 지적 반영(구현 수정)**
  - 사용자가 처음 구현한 `SearchViewModel`과 `SearchDateText`에 리뷰 지적을 반영하는 수정은 AI가 했다:
    - 입력은 그대로 보관하고, 공백 제거는 모드 판정과 제출에서만 한다.
    - 제출 카운터를 `private` 변수로 옮겼다.
    - 제출·선택을 `search(keyword:)` 하나로 합쳤다.
    - `deleteAll` 후 목록을 UseCase에서 다시 읽는다.
    - 포매터의 달력·로케일을 고정했다.
  - 결과물: [SearchViewModel.swift](../../GithubSearch/Presentation/Search/SearchViewModel.swift), [SearchDateText.swift](../../GithubSearch/Presentation/Common/SearchDateText.swift)
- **2차 평가**
  - 판정은 "통과"였다. 🔴 3건은 모두 반영됐다.
  - 참고 사항 3건:
    - N1: 같은 값 입력이 결과 모드를 푸는 문제를 4단계에서 확인한다는 내용이 계획에 없음
    - N2: 전체 삭제 테스트가 `isEmpty`만 봄
    - N3: 저장 요청을 공백 제거 값으로 비교함
  - 요청에 따라 N1(8절 사람 확인 문구)과 N2(테스트 검증 한 줄)를 추가했다.
- **마무리**
  - PR 본문 초안을 썼다.
  - 계획 10절의 3단계를 "완료"로 바꿨다.
  - AC 표 상태: AC1-14·15·17·19·24는 "완료", 나머지 14행은 "3단계 완료"

## 내 판단


| 항목           | AI 제안                                                        | 결정                                                                                        | 이유                                                                                       |
| ------------ | ------------------------------------------------------------ | ----------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------- |
| ViewModel 형태 | 계획대로 `@Observable` + 프로퍼티·메서드                                | 수정: `State` + `Action`(`send`) 단방향, `ObservableObject` + `@Published`로 직접 바꿈. 계획 문서 수정 요청 | 화면의 입력을 Action 하나로 모아 상태 변경 경로를 send 한 곳으로 제한하기 위해                                       |
| 형태 변경 검토 결과  | `.queryChanged` 추가, `ObservableObject` 채택, 빈 `case`에 `break` | 수용                                                                                        | `State` + `Action`(`send`) 단방향 구조 변경 시 누락한 내용 반영                                         |
| 띄어쓰기 검색어 테스트 | 입력값을 그대로 보관하는지만 확인                                           | 수정: 실제 입력 과정을 흉내 내 `"swift ui"` 검색·저장까지 확인하는 테스트로                                         | ""swift ui"로 검색하면 "swift ui"가 최근 검색어로 등록되어야 하는 것 같은데 해당 테스트 케이스는 이 케이스를 포함하지 못할 것 같습니다." |
| 1차 평가 🔴 지적  | 입력은 그대로 보관, `State.id` 제거, `SearchDateText` 달력·로케일 고정 등      | 수용                                                                                        | 불필요한 `State` 추가에 대한 리뷰 내용 반영                                                             |
| 2차 평가 참고 사항  | N1 계획 문구, N2 테스트 한 줄 추가                                      | 수용                                                                                        | 추가적으로 확인이 필요한 항목에 대해 반영                                                                  |


## 검증

- **테스트 작성 직후**
  - AI는 `build-for-testing`만 실행했다. 테스트 빌드는 성공했고 경고는 0건이었다.
  - 새 테스트 23개가 실패하는지는 껍데기 코드를 읽고 판단했다.
  - 사용자 쪽 실패 확인 결과는 대화에 남지 않았다. (작성 필요)
- **1차 구현 후**
  - 사용자가 "테스트 그린"이라고 보고했지만, 그때 `SearchDateText`는 껍데기였다. AI와 평가 에이전트가 날짜 테스트 2개는 통과할 수 없다고 짚었다.
  - 이후 사용자가 `SearchDateText`를 구현하고 해당 테스트 통과를 확인했다.
- **최종**
  - 사용자가 Xcode에서 전체 단위 테스트 60개 통과를 확인했다(Presentation 24, Data 7, Domain 29, 템플릿 1).

- **독립 평가**
  - `implementation-reviewer`가 2회 평가했다. 1차는 "수정 필요", 2차는 "통과"였다.
  - 두 번 모두 테스트 실행 없이 `build-for-testing`과 코드 판단으로 평가했고, 경고는 0건이었다.
  - 2차에서 테스트 변경이 기존 테스트를 약하게 만들지 않았다는 것(추가만 있고 삭제 없음)을 확인했다.
  - 스크립트로 두 가지를 확인했다. 날짜 형식은 `03. 09.`와 `12. 25.`로 나왔고, 실행 중에 시간대가 바뀌어도 캐시한 포매터가 새 시간대를 따랐다.
- **AI가 놓쳤다가 바로잡힌 것**
  - AI가 처음 제안한 띄어쓰기 테스트는 실제 문제(입력 중 공백이 지워져 `"swiftui"`로 등록됨)를 잡지 못했다. 사용자 지적으로 바꿨다.
- **사람 확인 AC**: 3단계 화면 부분과 새로 추가한 "결과 영역 유지" 항목은 4단계에서 확인한다(미확인).