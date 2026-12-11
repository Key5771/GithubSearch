# 11. 화면 이동·의존성 전달 구조 리팩토링 (Coordinator)

- 날짜: 2026-12-11
- 도구: Claude Code (Claude Opus 5.5), 스킬 `/make-plan`·`gwt-ac`·`/step-tests`·`/prompt-log`, 서브에이전트 `plan-reviewer`·`implementation-reviewer`
- 관련 이슈·PR: [#29](https://github.com/Key5771/GithubSearch/issues/29), [#30](https://github.com/Key5771/GithubSearch/pull/30)

## 목적

검색 결과 5단계 평가에서 미뤄 둔 두 가지를 정리했다. 하나는 App `body`가 평가될 때마다 결과 ViewModel 팩토리와 네트워크 클라이언트가 새로 만들어지는 문제이고, 다른 하나는 `NavigationLink`로 하던 화면 이동이다.
화면 이동은 Coordinator로 옮기고, ViewModel은 `@autoclosure` 대신 객체로 전달했다.
AI는 계획 작성, 인수조건 작성, 단계별 테스트 작성, 독립 평가 요청을 맡았다.

## 프롬프트

계획:

> [https://github.com/Key5771/GithubSearch/issues/29](https://github.com/Key5771/GithubSearch/issues/29)  
> 해당 이슈를 만들었습니다. 확인해주세요.

> Coordinator는 App이 갖는 구조를, SearchViewModel, SearchResultViewModel은 현재 클로저를 전달하는 형태가 아니라 객체를 전달하는 형태로 진행하려고 합니다.  
> 각 화면이 Coordinator를 protocol로 만들어서 화면 이동에 대한 정의를 하고 그걸 App에서 구현해서 화면 전환을 하는 방식입니다.  
> Coordinator에 대한 테스트도 추가합니다.  
> 계획 문서부터 진행하려고 합니다.

AI가 처음 제안한 `SearchCoordinator`(`resultViewModel(for:)`로 결과 ViewModel을 돌려주는 프로토콜)에 대한 답:

> 이렇게 ViewModel을 만드는 로직이 Coordinator여야 하나요? 현재 화면 이동은 SearchResultView -&gt; RepoWebView만 있는 걸로 보이고, SearchView -&gt; SearchResultView는 View 교체로 보입니다.  
> SearchResultCoordinator는 맞는 것 같고 SearchCoordinator는 SearchResultView로 전환하는 내용이 맞지 않을까 싶어요.

> 그 방향으로 계획 문서 수정 진행해주세요.  
> 아니 새로운 계획을 만드는 게 낫지 않을까요?

AI가 지금까지 정한 내용을 인자로 정리해 주었고, 사용자가 그대로 실행했다.

> /make-plan [https://github.com/Key5771/GithubSearch/issues/29](https://github.com/Key5771/GithubSearch/issues/29)  
> 결정 사항:  
>
> - AppCoordinator는 App이 소유(@StateObject)하고, NavigationStack(path)과 이동 경로 AppRoute도 App에 둔다  
> - 화면마다 Presentation에 Coordinator 프로토콜을 둔다: SearchCoordinator(결과 모드에서 보여 줄 결과 화면 제공, associatedtype), SearchResultCoordinator(showRepository). App이 구현한다  
> - SearchViewModel, SearchResultViewModel은 @autoclosure가 아니라 객체로 전달한다. 결과 ViewModel은 AppCoordinator가 제출별로 만들어 보관한다  
> - 결과 모드 이탈 시 해제(P11)는 AppCoordinator가 SearchViewModel 상태를 구독해 처리한다  
> - 결과 ViewModel 팩토리와 네트워크 클라이언트는 앱 수명 동안 하나만 만든다  
> - .cancel 경로는 되살리지 않고 현재 방식(검색어 비움으로 취소)을 유지한다  
> - Coordinator 단위 테스트를 추가한다  
> - 기존 두 계획 문서(search-screen-plan, search-result-plan)의 관련 절은 이 계획의 단계에서 고친다

계획 평가 결과에 대한 답:

> 위 제안대로 반영을 합니다.  
> 한 가지 추가 요구 사항이 있습니다. SearchViewModel 또한 Factory로 분리하고 SearchResultViewModel과 같은 형태로 구성합니다.

> ViewModel을 구성하기 위한 내용들을 AppAssembly에 두고 ViewModel 생성에서는 그걸 사용하는 방식으로 진행합니다.  
> 권장안 대로 진행하고 문서는 최신화를 주기적으로 합니다.

> 리뷰 다시 진행합니다.  
> 반영하고 리뷰 다시 진행합니다.  
> 2번 반영하고 gwt-ac로 인수조건 만들어주세요.

단계 진행:

> 커밋 완료했습니다. 단계별로 진행합니다.  
> /step-tests 1  
> 테스트 통과 확인. 1단계 구현 평가해주세요.  
> 커밋은 단계별로 진행하려고 합니다. 1단계 완료처리 합니다.  
> /step-tests 2  
> AC3-16는 테스트가 어려워 확인하지 못했고 나머지는 확인 완료했습니다.  
> 2단계 완료 처리합니다.  
> /step-tests 3  
> 3단계 구현 평가해주세요.  
> 1, 4번 반영합니다.  
> AC3-18 확인 완료했습니다. 3단계 완료 처리합니다.  
> [https://github.com/Key5771/GithubSearch/pull/30](https://github.com/Key5771/GithubSearch/pull/30) PR 생성 완료했습니다.

(일부 프롬프트는 원문을 싣지 않았다.)

## AI 결과 요약

- **계획** ([navigation-coordinator-plan.md](../plans/navigation-coordinator-plan.md))
  - 첫 설계에서 AI는 `SearchCoordinator`가 결과 ViewModel을 돌려주게 했다. 사용자가 "ViewModel 생성은 화면 이동이 아니다"라고 지적했다. 이에 따라 `SearchCoordinator`는 결과 화면을 제공하고(`associatedtype ResultView`), `SearchResultCoordinator`는 `showRepository`를 맡도록 바꿨다.
  - 사용자가 기존 계획을 고치는 대신 새 계획 문서를 만들기로 했다. AI는 그 근거를 설명했다. 기존 두 계획은 단계와 AC가 모두 닫혀 있고, 리팩토링 범위가 원래 요구사항과 섞이지 않게 하려는 것이었다.
  - 계획의 주요 내용
    - R1~R7: 팩토리 한 번 생성, 이동 위임, 객체 전달, 테스트, 문서 갱신, 화살표 제거, 검색 ViewModel 팩토리
    - K1~K6: 유지해야 하는 동작
    - C0~C8: `AppCoordinator` 동작 규칙. 결과 ViewModel은 현재 결과 모드의 제출에 대해서만 보관하고, 모드가 바뀐 `send`가 끝날 때 놓는다.
    - 3단계: 1단계 `AppCoordinator`와 테스트, 2단계 View·App 연결, 3단계 문서 갱신
  - `/make-plan` 진행 중 사용자에게 두 가지를 물었다. 결과 행 모양은 "화살표 없이", 팩토리 위치는 "App으로 이동"으로 답을 받았다.
  - AI가 [CLAUDE.md](../../CLAUDE.md)의 기준 문서에 새 계획을 추가했다(사용자 요청).
- **계획 평가** (`plan-reviewer` 4회)
  - 1차: 수정 필요
    - 🔴 1단계에서 팩토리를 App으로 옮기면 1단계 grep 점검을 통과할 수 없다
    - 🟡 C2 해제 시점이 모호하다
    - 🟡 README 갱신이 빠졌다
    - 🟡 화살표 제거가 범위에 없다
    - AI가 반영했다. 팩토리 이동은 2단계로 옮기고 grep에 단계 표시를 달았다. R7도 함께 넣었다.
  - 2차: 승인
    - 🟡 `AppAssembly` 처리가 정해지지 않았다
    - 🟡 README 항목이 빠졌다
    - 🟡 R1 검증 기준이 없다
    - 🟡 결과 ViewModel 보관이 화면 관찰 대상인지 정해지지 않았다
    - 사용자 결정(`AppAssembly`는 의존성 조립, 팩토리는 그 의존성 사용)과 함께 반영했다.
  - 3차: 승인
    - 🟡 `resultView` 주석이 C1과 충돌한다
    - 🟡 비보관 규칙에 테스트가 없다
    - 🟡 가짜 팩토리가 ViewModel을 잡으면 해제 테스트가 무의미해진다
    - 반영했다.
  - 4차: 승인. 🟡 2번(8절 소제목에 몰린 테스트 더블 설명)만 반영했다(사용자 선택).
- **인수조건** ([navigation-coordinator-ac.md](../plans/navigation-coordinator-ac.md)): `gwt-ac`로 AC3-01~18을 만들었다(정상 5, 경계 7, 유지 3, 비기능 3).
- **1단계: `AppCoordinator`**
  - `/step-tests 1`로 만든 것
    - 선언: Coordinator 프로토콜 두 개, `SearchViewModelFactory`, `AppRoute`, `AppCoordinator` 껍데기
    - 가짜 팩토리 두 개
    - [AppCoordinatorTests.swift](../../GithubSearchTests/App/AppCoordinatorTests.swift) 테스트 8개
  - 해제 테스트는 약한 참조로 확인한다. 해제 전에 "보관 중인지"를 `#require`로 먼저 확인해, 처음부터 보관하지 않는 구현이 해제 테스트를 통과하지 못하게 했다.
  - 껍데기로도 통과하는 C0 테스트는 계약 구조상 피할 수 없다고 보고했다. `searchViewModel`이 옵셔널이 아니라서 껍데기도 팩토리를 불러야 하기 때문이다.
  - [AppCoordinator.swift](../../GithubSearch/App/AppCoordinator.swift) 구현
    - `searchViewModel.$state` 구독으로 결과 모드 이탈 시 보관을 놓는다. `@Published`가 값을 바꾸기 직전에 동기로 알리므로 `send` 안에서 끝난다.
    - 보관 상태는 `@Published`가 아닌 `private var`다.
  - 평가: 통과. ⚪ 2건(C1 다른 제출 경우, C2 생성 시점)은 반영하지 않았다.
- **2단계: View·App 연결** (AI가 구현, 사용자 요청)
  - 팩토리 프로토콜을 App으로 옮겼다.
  - [AppAssembly.swift](../../GithubSearch/App/AppAssembly.swift): `struct`로 바꿨다. `init`에서 의존성을 한 번 만들고 `makeAppCoordinator()`가 이를 사용한다. `DefaultSearchViewModelFactory`를 추가했다.
  - [GithubSearchApp.swift](../../GithubSearch/App/GithubSearchApp.swift): `init`에서 `@StateObject` Coordinator를 만들고, `NavigationStack(path:)`와 `navigationDestination`을 둔다.
  - [SearchView.swift](../../GithubSearch/Presentation/Search/SearchView.swift): 제네릭 `SearchView<Coordinator>`로 바꾸고 `@ObservedObject`로 ViewModel을 받는다. `NavigationStack`을 없앴다.
  - [SearchResultView.swift](../../GithubSearch/Presentation/SearchResult/View/SearchResultView.swift): 행을 버튼으로 바꿔 `showRepository`를 호출한다. 화살표는 없다.
  - Presentation 주석에 `AppCoordinator` 이름을 적었다가 3절 grep에 걸려 "소유자"로 고쳤다.
  - AI는 웹 화면에서 돌아올 때마다 `.onAppear`가 다시 불리는 동작 차이를 미리 알렸다. 평가에서도 ⚪(보이는 동작은 같음)로 나왔다.
  - 평가: 통과. AC3-16은 사람이 확인하지 못해 R1 코드 리뷰로 판정했다.
- **3단계: 문서 갱신** (AI가 작성, 사용자 요청)
  - 대상: [search-result-plan.md](../plans/search-result-plan.md) 2·3·5·6절, [search-screen-plan.md](../plans/search-screen-plan.md) 3·5절, 두 문서의 변경 이력, [README.md](../../README.md)의 구조 트리·설계·Coordinator 절
  - 평가: 통과. 🟡 README 테스트 구성 표에 App 행이 없다. ⚪ 결과 문서 2절의 "push는 `AppCoordinator`가 한다"가 실제와 다르다. 이 둘을 반영했다(사용자 선택).
- **마무리**
  - 단계마다 계획 10절과 AC 표의 상태를 바꿨다. AC 표에는 기존 문서처럼 "상태" 열을 추가했다.
  - 단계별 커밋 메시지와 PR 본문 초안을 썼다.
  - 5단계 때 메모리에 저장했던 "코드 정리 이슈" 항목을 지웠다. 이번 이슈에서 해결됐기 때문이다.

## 내 판단


| 항목                      | AI 제안                                          | 결정                                     | 이유                                                                          |
| ----------------------- | ---------------------------------------------- | -------------------------------------- | --------------------------------------------------------------------------- |
| `SearchCoordinator`의 역할 | 제출별 결과 ViewModel을 돌려줌(`resultViewModel(for:)`) | 거절: 결과 화면 제공으로 변경                      | "SearchView -&gt; SearchResultView는 View 교체로 보입니다." ViewModel 생성은 화면 이동이 아님 |
| 계획 문서 형태                | 기존 계획 수정                                       | 수정: 새 계획 문서                            | "새로운 계획을 만드는 게 낫지 않을까요?"                                                    |
| 결과 행 모양                 | 화살표 유지 또는 제거                                   | 화살표 없이                                 | 중요한 요소가 아니고 예시 화면에도 없음                                                      |
| 팩토리 위치                  | App으로 이동(추천) 또는 Presentation 유지                | App으로 이동                               | Presentation에서 갖고 있을 이유가 없고 App에서 화면을 조립                                    |
| 1차 평가 반영                | 팩토리 이동을 2단계로, C2 시점, README, R6                | 수용 + R7 추가                             | "SearchViewModel 또한 Factory로 분리하고 SearchResultViewModel과 같은 형태로 구성합니다."     |
| `AppAssembly` 처리        | 구체 타입 조립 담당으로 유지                               | 수정: 의존성을 `AppAssembly`에 두고 팩토리는 그것을 사용 | "ViewModel을 구성하기 위한 내용들을 AppAssembly에 두고 ViewModel 생성에서는 그걸 사용하는 방식"        |
| 2·3차 평가 권장 사항           | 문서 수정안                                         | 수용                                     | "권장안 대로 진행"                                                                 |
| 커밋 단위                   | 테스트·구현을 나눈 커밋                                  | 수정: 단계별 커밋                             | "커밋은 단계별로 진행하려고 합니다."                                                       |
| AC3-16 확인 방법            | 코드 리뷰로 판정                                      | 수용                                     | "AC3-16는 테스트가 어려워 확인하지 못했고"                                                 |
| 3단계 평가 권장 사항            | 1, 2, 4번 반영, 3번 유지                             | 1, 4번만 반영                              | 불필요한 내용으로 판단                                                                |


## 검증

- **빌드:** AI는 변경마다 `build-for-testing`만 실행했다. 평가 에이전트도 단계마다 따로 빌드했다(3단계는 Swift 변경이 없어 생략). 최종 테스트 빌드는 성공했고 Swift 경고는 0건이었다.
- **단위 테스트:** 사용자가 Xcode에서 실행했다. 1·2단계 모두 전체 통과를 보고했다. AI는 테스트를 실행하지 않았다.
- **3절 점검:** 2단계 평가에서 13개 모두 통과했다(이 계획 4개, 짝 문서 3개, 결과 문서 6개).
- **독립 평가**
  - `plan-reviewer` 4회: 수정 필요 → 승인 3회
  - `implementation-reviewer` 3회: 단계마다 통과
- **사람 확인 (두 시뮬레이터):** AC3-03 ~ 06, AC3-10 ~ 15, AC3-18은 사용자가 확인했다. AC3-16은 화면으로 확인할 수 없어 코드 리뷰로 판정했다.
- **AI가 틀렸거나 놓쳤다가 바로잡힌 것**
  - **Coordinator 역할 설계:** AI가 처음에 ViewModel 생성을 `SearchCoordinator`의 요구사항으로 넣었다. 사용자의 지적으로 결과 화면 제공으로 바뀌었다.
  - **단계 경계:** 첫 계획은 1단계에서 팩토리를 옮기게 해, 1단계 확인 기준(grep)을 통과할 수 없었다. 1차 계획 평가에서 🔴로 지적됐다.
  - **주석의 타입 이름:** 2단계에서 Presentation 주석에 `AppCoordinator`를 적어 3절 grep에 걸렸다. AI가 빌드 직후 점검에서 발견해 고쳤다.
  - **문서 표현:** 결과 문서 2절에 "push는 `AppCoordinator`가 한다"고 적었다. 실제로는 이동 경로만 추가하고 push는 App의 스택이 한다. 3단계 평가에서 지적돼 고쳤다.