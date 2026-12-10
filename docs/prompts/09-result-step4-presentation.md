# 09. 검색 결과 4단계: Presentation (ViewModel·오류 문구)

- 날짜: 2026-12-10
- 도구: Claude Code (Claude Opus 5.5), 스킬 `/step-tests`, `/prompt-log`, 서브에이전트 `implementation-reviewer`
- 관련 이슈·PR: [#23](https://github.com/Key5771/GithubSearch/issues/23), [#24](https://github.com/Key5771/GithubSearch/pull/24)

## 목적

[search-result-plan.md](../plans/search-result-plan.md) 10절 4단계를 진행했다. 범위는 검색 결과 목록의 상태와 다음 페이지 불러오기를 다루는 Presentation 계층이다.
AI에게 계획 8절 Presentation 테스트와 테스트 더블을 쓰게 했다. 테스트 실행 중 생긴 문제의 원인 분석과 테스트 방식 재구성, ViewModel 구현 마무리, 독립 평가도 AI에게 맡겼다.

## 프롬프트

테스트 작성:

> /step-tests 4

AI가 "계획은 `@Observable`인데 검색 화면 ViewModel은 State/Action 형태다. 어느 쪽으로 할까"라고 물었고, "State/Action으로 맞춤"을 골랐다.

테스트 실행 문제:

> 테스트 실행 시 로그입니다. 실패는 하는데, 전체가 실패하는게 아니라 특정 케이스 하나에서 실패하고 있는 것으로 보입니다.  
> itemAtIndexNMinus11_requestsNothing 테스트 케이스에서 Task 300: Fatal error: Index out of range 에러가 발생하고 있습니다.  
> Test exceeded execution time allowance of 1 minute  
> 이런 에러가 발생하면서 테스트 실행이 안 되고 있습니다.  
> 전반적으로 테스트 환경 구축을 다시 진행하려고 합니다.

AI가 "테스트가 ViewModel의 작업 완료를 알 수단"으로 두 가지 방식을 제시했고, "VM이 작업을 노출"을 골랐다.

> 전체가 실패하는 것 확인했습니다. 그런데 아래 로그를 보면 Thread Performance Checker 로그가 있는데 어디서 발생하고 있는건지 확인해주세요.  
> 계획 문서 수정 제안 반영해주세요.

(첫 번째·세 번째 메시지에는 Xcode 테스트 로그를 함께 붙였다.)

구현:

> 커밋 진행했습니다. 구현 시작하겠습니다.  
> SearchErrorMessage 작업 및 테스트 완료  
> .itemAppeared는 이름만으로 정확히 어떤 액션인지 알기 힘든 것 같습니다. 간단한 설명을 해주세요.

평가와 지적 반영:

> 테스트 통과 확인. 4단계 구현 평가해줘  
> SearchResultViewModel의 keyword를 외부에서 읽을 경우가 없을 것으로 보이는데 private으로 선언해도 되지 않을까요?  
> 계획 문서 수정 진행해주세요.  
> 2번 : 근거 주석으로 추가합니다.  
> 3번 : didSet은 방어코드로 사용할 수 있을 것으로 보입니다.  
> 5번 : 테스트 추가합니다.

마무리:

> 테스트 통과 확인. 4단계 완료 처리해주세요.  
> PR 초안 알려주세요.  
> /prompt-log 4 이슈([https://github.com/Key5771/GithubSearch/issues/23](https://github.com/Key5771/GithubSearch/issues/23)), PR([https://github.com/Key5771/GithubSearch/pull/24](https://github.com/Key5771/GithubSearch/pull/24))

## AI 결과 요약

- **테스트 작성** (`/step-tests 4`)
  - 계획 6절은 `@Observable` + 개별 메서드였지만, 검색 화면 `SearchViewModel`은 이미 State/Action 형태였다. AI가 이 불일치를 짚고 형태를 물었다.
  - 선언: [SearchResultPhase.swift](../../GithubSearch/Presentation/SearchResult/SearchResultPhase.swift), [NextPageState.swift](../../GithubSearch/Presentation/SearchResult/NextPageState.swift), `SearchResultViewModel`·`SearchErrorMessage` 껍데기
  - 테스트: [SearchResultViewModelTests.swift](../../GithubSearchTests/Presentation/SearchResultViewModelTests.swift)(4단계 AC 21행, 계획 8절 Presentation 항목), [SearchErrorMessageTests.swift](../../GithubSearchTests/Presentation/SearchErrorMessageTests.swift)
  - 처음 테스트 더블은 응답 시점을 테스트가 정하는 Fake였다. 테스트는 "요청·상태가 올 때까지" 기다렸다.
- **테스트 실행 문제와 재구성**
  - 1차 문제 "실패가 하나만 보임": 껍데기에서는 모두 실패해야 맞다. 원인은 Fake의 기다림이 테스트 시간 제한의 취소에 반응하지 않는 것이라고 진단했다. 기다림을 취소에 반응하도록 고치고, 그 과정의 경쟁 조건도 함께 막았다.
  - 2차 문제 "Index out of range": 기다림이 풀리면서, 1페이지가 오지 않은 상태로 `items[19]`에 접근해 충돌했다. 1페이지 도우미에 `#require`를 넣어 멈추게 했다.
  - 3차 "시간 제한으로 실행이 안 됨, 테스트 환경을 다시 구축": 구현이 비면 1분을 기다린 뒤 실패하는 구조 자체가 문제였다. AI가 두 방식을 제시했고, 사용자가 "VM이 작업을 노출"을 골랐다.
    - [FakeSearchRepositoriesUseCase.swift](../../GithubSearchTests/TestDoubles/FakeSearchRepositoriesUseCase.swift)를 다시 썼다. 미리 정한 응답을 즉시 돌려주고, `onRequest`로 요청 시점의 상태를 기록한다. `.suspendUntilCancelled`는 P11 취소 검증에만 쓴다.
    - ViewModel에 `private(set) var task`를 두고, 테스트는 그 작업이 끝날 때까지 기다린 뒤 검사한다. 작업이 없으면 바로 실패한다.
    - `Task.yield()` 반복(`settle()`)과 `$state.values` 구독을 없앴다.
  - 계획 문서 반영 (사용자 요청): 2절 상태 관리 행, 6절 State/Action 선언·`task`·"`send` 안에서 바로 상태 변화" 규칙, 8절 테스트 더블 설명과 P11 항목, 변경 이력
- **구현**
  - `SearchErrorMessage`: 사용자가 구현했다. AI가 문구가 계획 4절 표와 같은지 확인했다.
  - `.itemAppeared` 질문: 행이 나타날 때 View가 보내는 다음 페이지 판단 신호라고 설명했다. 조건은 `phase == .loaded`, `nextPageState == .idle`, 인덱스 n-10 이상이다.
  - 구현 중이던 코드에서 `.itemAppeared`가 `phase`를 바꾸고 있는 점과, `totalCountText` 위치가 테스트와 맞지 않는 점을 짚었다. 사용자가 `totalCountText`를 ViewModel 쪽으로 되돌렸다.
  - [SearchResultViewModel.swift](../../GithubSearch/Presentation/SearchResult/SearchResultViewModel.swift): 사용자가 시작한 구현을 사용자 요청으로 AI가 마무리했다.
    - 첫 페이지·다음 페이지 요청과 반영, 중복 제거, 페이지 상한, P8a, 다시 시도
    - P11: 작업이 `weak self`로 응답을 기다리는 동안 ViewModel을 붙잡지 않게 하고, `deinit`에서 취소한다. 기존 코드는 작업 첫 줄의 `guard let self`가 ViewModel을 붙잡는 구조였다.
    - 취소된 작업의 결과는 반영하지 않는다(3단계에서 넘어온 확인 항목).
    - 사용자가 만든 `didSet` 취소, `en_US` 포맷, 계약 밖 오류의 `.decoding` 처리는 그대로 두었다.
  - 요청 코드 구조: 응답 반영 방식을 고르는 클로저가 꼭 필요한지 질문을 받았다. AI가 클로저의 이유(`self`를 잡지 않기 위함)와 대안(요청 종류 enum)을 설명했고, 사용자가 대안을 골라 AI가 `PageKind` enum으로 바꿨다.
- **평가** (`implementation-reviewer`): 판정 "수정 필요", 🔴 1건, 🟢 7건
  - 🔴 1: 계획 6절은 `let keyword`인데 코드는 `private let keyword`
  - 🟢 중 반영 대상으로 제안된 것: 계약 밖 오류의 `.decoding` 처리 근거, `didSet`이 P8a에서 자기 작업을 취소하는 점, AC2-11 테스트가 요청 수를 확인하지 않음
  - P0~P14, 동시성 규칙(`deinit` 취소 방식 포함), 3절 점검, 빌드 경고는 모두 통과
- **지적 반영**
  - 🔴 1: 사용자 판단에 따라 계획 6절을 `private let keyword`, `private let useCase`로 고치고 변경 이력을 추가했다.
  - 🟢 2·3: 근거 주석을 추가했다. `didSet`은 방어 코드로 유지하고, P8a에서 생기는 주의점을 주석에 남겼다.
  - 🟢 5: AC2-11 테스트에 `#expect(useCase.requests == [request(page: 1)])`를 추가했다.
- **마무리**
  - 계획 10절의 4단계를 "완료"로 바꿨다.
  - AC 표 상태 열: 완료 10행, 4단계 완료 11행(이 중 AC2-24~26은 3단계 완료에서 바뀜)
  - PR 본문 초안을 썼다.

## 내 판단


| 항목                      | AI 제안                                                                   | 결정                   | 이유                                                         |
| ----------------------- | ----------------------------------------------------------------------- | -------------------- | ---------------------------------------------------------- |
| ViewModel 형태            | State/Action으로 맞춤(추천) 또는 계획대로 `@Observable`                             | 수용: State/Action     | SearchViewModel과의 형식 통일                                    |
| 테스트 방식                  | (1) VM이 요청 작업을 노출하고 테스트가 완료를 기다림(추천) (2) Fake 즉시 응답 + `Task.yield()` 반복 | 수용: (1)              | 시간 제한 초과로 테스트 실행이 안 되어 "테스트 환경 구축을 다시 진행"하기로 함             |
| `totalCountText` 위치     | 테스트에 맞추거나 계획대로 ViewModel 쪽으로 되돌리기                                       | ViewModel 쪽으로 직접 되돌림 | 테스트 코드 빌드 실패 해결                                            |
| ViewModel 구현 주체         | (구현에 속하므로 사용자 몫으로 남김)                                                   | AI에게 마무리 요청          | 일부 엣지 케이스 수정을 위함                                           |
| 응답 반영 방식                | 클로저 유지 또는 요청 종류 enum                                                    | 수정: enum             | 명시적으로 enum으로 나눠 가독성 향상                                     |
| 🔴 `keyword` 공개 여부      | (a) 코드에서 `private` 제거 (b) 계획을 `private`로 수정                             | (b)                  | "keyword를 외부에서 읽을 경우가 없을 것으로 보이는데 private으로 선언해도 되지 않을까요?" |
| 🟢 계약 밖 오류의 `.decoding` | 근거 주석 또는 계획 기록                                                          | 근거 주석                | 의도를 주석으로 추가                                                |
| 🟢 `didSet` 이전 작업 취소    | 주석 또는 삭제                                                                | 유지 + 주석              | "didSet은 방어코드로 사용할 수 있을 것으로 보입니다."                         |
| 🟢 AC2-11 요청 수 확인       | 테스트에 한 줄 추가                                                             | 수용                   | 테스트 강화                                                     |


## 검증

- **빌드:** AI는 변경마다 `build-for-testing`만 실행했다. 최종 테스트 빌드는 성공했고 Swift 경고는 0건이었다.
  - 중간에 `$state.values`를 쓰면서 `Combine` import가 빠져 빌드가 한 번 실패했고, AI가 고쳤다. 이 구독은 재구성 때 없앴다.
- **실패 확인:** 사용자가 재구성한 테스트를 Xcode에서 실행해 구현 전 전체 실패를 확인했다("전체가 실패하는 것 확인했습니다"). 로그 기준 24개 테스트, 52개 issue, 약 0.05초였다.
- **단위 테스트:** 사용자가 Xcode에서 통과를 두 번 확인했다(평가 전, 🟢 반영 후). AI는 테스트를 실행하지 않았다.
- **3절 점검:** 이 문서 6개와 짝 문서 3개, 모두 통과했다(AI 실행, 평가 에이전트 재확인).
- **독립 평가:** `implementation-reviewer` 1회. 판정 "수정 필요"(🔴 1). 계획 수정으로 해결했고, 재평가는 하지 않았다.
- **AI가 틀렸거나 놓쳤다가 바로잡힌 것**
  - AI가 처음 짠 테스트는 "요청·상태가 올 때까지 기다리는" 방식이었다. 구현이 비어 있으면 1분 시간 제한까지 멈췄고, 실패가 하나만 보고됐다.
  - 이를 고치는 과정에서 AI가 두 번 덧대어 수정했다. 기다림을 취소에 반응하게 고쳤더니 이번에는 인덱스 충돌이 났다. 결국 사용자가 테스트 환경 재구축을 결정해 방식을 바꿨다.
  - "왜 하필 그 테스트 하나만 보고됐는가"는 AI가 실행 순서를 확인하지 못해 단정하지 못했다.
  - 처음 테스트에는 `Task.yield()` 반복(`settle()`)으로 "요청하지 않음"을 확인하는 부분이 있었다. 시간에 기대지는 않지만 결정적이라고 보기 어려워, 재구성 때 없앴다.
  - AI가 PR 초안에 적은 테스트 수(`SearchResultViewModelTests` 25개 함수, 29회 실행)가 틀렸다. 실제로는 24개 함수, 28회 실행이다. (PR #24 본문 수정 필요 여부는 사용자 확인)