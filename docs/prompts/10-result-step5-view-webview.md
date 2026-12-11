# 10. 검색 결과 5단계: 결과 화면 View·저장소 웹 화면·App 조립

- 날짜: 2026-12-10 ~ 2026-12-11
- 도구: Claude Code (Claude Opus 5.5), 스킬 `/prompt-log`, 서브에이전트 `implementation-reviewer`
- 관련 이슈·PR: [#25](https://github.com/Key5771/GithubSearch/issues/25), [#26](https://github.com/Key5771/GithubSearch/pull/26)

## 목적

[search-result-plan.md](../plans/search-result-plan.md) 10절 5단계를 진행했다. 범위는 결과 화면 View, 저장소 웹 화면, 짝 문서 결과 모드 임시 화면 교체, App 의존성 조립이다.
이 단계는 화면 작업이라 `/step-tests`로 테스트를 먼저 쓰지 않았다. AI는 골격 작성, 구조 선택지 제시, 화면 버그 원인 분석, 독립 평가, 계획 문서 수정을 맡았다.

## 프롬프트

결과 화면:

> https://github.com/Key5771/GithubSearch/issues/25 이제 화면 구현 시작합니다.  
> SearchView 구조를 확인하고 SearchResultView의 기초 골격을 잡아주세요.  
> makeSearchResultViewModel 이 SearchView에 있는 구조보다는 다른 구조를 선택하려고 해요.

AI가 결과 ViewModel을 만드는 구조 몇 가지를 제시했고, "팩토리(컨테이너) 객체"를 골랐다.

> 그대로 진행해주세요. 계획 문서도 수정해주세요.  
> 첫 페이지에서 두 번째 페이지로 넘어갈 때는 아래에 indicator가 실행되는데 두 번째 페이지에서 세 번째 페이지로 넘어갈 때는 indicator가 실행되지 않는 문제가 있습니다.  
> 현재 필수 기능 구현을 완료했습니다. 리뷰 진행해주세요.

첫 평가 결과에 대한 답:

> 1. 웹 화면 연결은 별도의 커밋으로 진행할 예정입니다. 지금은 검색 결과 화면 리뷰만 진행합니다.  
> 2. 수정 권장안 확인해주세요.  
> 3. ViewModel을 ObservedObject로 변경했는데 확인 부탁드립니다.  
> 4. 주석 수정합니다.  
> 5. 수정 권장안 확인해주세요.  
>
> 해당 내용으로 수정 진행합니다.  
> 테스트 통과 확인. 5단계 다시 리뷰 진행해주세요

웹 화면:

> 기존에 SwiftUI에서 WKWebView를 사용할 때는 UIKit을 이용하여 사용하는 방법으로 진행했었는데 SwiftUI에서 WKWebView를 사용하는 별도의 방법이 있나요?  
> A 방식으로 웹 화면 구현 진행하겠습니다. 기초 골격 문서를 추가해주세요.  
> 웹화면으로 이동하는 동작은 Coordinator를 두고 해당 Coordinator에서 화면을 이동하도록 처리하려고 합니다.  
> 일단은 기본 구조로 이어가고 별도의 이슈에서 코드 개선 작업을 이어갑니다.  
> 현재 웹뷰 연결 작업 완료했습니다. 리뷰 진행해주세요.  
> WebKitView를 수정하고 있는데 indicatorView를 Coordinator에 전달하는 방향이 좋을까요?

검색창 취소 문제(P10)와 재평가:

> P10 위험은 실제로 발생하고 있네요.  
> 계획 문서 수정 진행해주세요.  
> 다시 한 번 리뷰 진행합니다.  
> 5번 테스트 추가해주세요.  
> 코드 반영했고 테스트 성공했습니다. 5단계 전체를 다시 리뷰 진행합니다.  
> 1. b로 유지하고 계획 문서 수정 진행해주세요.  
> 2. 문서 반영해주세요.  
> 3. 이건 코드 정리 이슈에서 수정합니다. 메모리에 저장하고 코드 정리 이슈를 만들 때 알려주세요.

마무리 (시뮬레이터 확인 보고, 완료 처리, 커밋 계획, PR 초안, 이 기록):

> AC 판정 - AC2-29 확인 완료 / AC2-30 확인 완료 - AC1-03, AC1-11 확인 완료  
> AC2-25~AC2-27을 제외한 항목을 모두 확인했습니다.  
> AC2-27 확인 완료 AC2-25 확인 완료  
> (나)로 진행하고 5단계 완료 처리해주세요.  
> 현재 코드 수정 및 문서 변경 사항이 모두 있어서 커밋 계획 알려주세요.  
> PR 초안 알려주세요.  
> /prompt-log 5 이슈([https://github.com/Key5771/GithubSearch/issues/25](https://github.com/Key5771/GithubSearch/issues/25)), PR([https://github.com/Key5771/GithubSearch/pull/26](https://github.com/Key5771/GithubSearch/pull/26))

(일부 프롬프트는 원문을 싣지 않았다.)

## AI 결과 요약

- **결과 화면 골격과 의존성 조립**
  - [SearchResultView.swift](../../GithubSearch/Presentation/SearchResult/View/SearchResultView.swift): AI가 골격을 썼다. phase별 화면(로딩, 실패와 `다시 시도`, 결과 없음, 목록), 총 개수 헤더, 하단 다음 페이지 영역이 들어 있다. 사용자가 `View/` 폴더로 옮기고 이어서 구현했다.
  - [SearchResultRepoRow.swift](../../GithubSearch/Presentation/SearchResult/View/SearchResultRepoRow.swift): 사용자가 만들었다(Kingfisher 썸네일, 이름, 소유자).
  - 결과 ViewModel 생성 구조: 사용자가 `SearchView` 안에서 만드는 방식 말고 다른 구조를 원했다. AI가 선택지를 제시했고, 사용자가 팩토리 객체를 골랐다.
    - AI가 [SearchResultViewModelFactory.swift](../../GithubSearch/Presentation/SearchResult/SearchResultViewModelFactory.swift)(Presentation 프로토콜)를 만들었다.
    - [AppAssembly.swift](../../GithubSearch/App/AppAssembly.swift)에 구현과 조립을 넣고, `SearchView` 생성자로 주입했다.
    - `.id(submission.id)`로 제출마다 결과 영역을 새로 만든다(S10, P11).
    - 짝 문서의 임시 결과 화면을 없앴다. 사용자는 이후 팩토리 구현을 `private`으로 바꿨다.
  - 계획 문서 반영(사용자 요청): 3절 트리, 6절 팩토리 문장, 변경 이력
- **하단 로딩 표시가 세 번째 페이지부터 안 보이는 문제**: List 안의 `ProgressView`가 한 번 사라졌다 다시 나타나면 보이지 않는 SwiftUI 동작이 원인이었다. AI가 `.id(viewModel.state.items.count)`로 매번 새로 만들게 고쳤다.
- **1차 평가** (`implementation-reviewer`, 웹 화면 포함 범위): "수정 필요"
  - 🔴 R4 웹 화면 없음
  - 🟡 검색 상태 종료 시 `.cancel`을 보내는 처리가 push 때 결과 모드를 풀 수 있음(P10 위험)
  - 🟡 `SearchView` body가 그려질 때마다 결과 ViewModel이 만들어짐
  - 🟢 주석, `.id(items.count)`의 한계(다음 페이지 실패 후 다시 시도할 때 같은 id)
- **1차 평가 후속 답변**
  - 3번(`@ObservedObject` 변경): AI가 실제 버그라고 판단했다. `SearchView`가 다시 그려질 때마다 시작하지 않은 새 ViewModel로 바뀌어 로딩에서 멈추고, 이전 ViewModel은 `deinit`에서 요청을 취소한다. `@StateObject`로 되돌리고 팩토리 호출을 autoclosure 인자 안으로 옮기는 수정을 권했다.
  - 2번(P10): push 대상이 없어 재현할 수 없으니 웹 화면 작업 때 확인하자고 했다. 후보 A(onChange 삭제)와 후보 B(경로 상태로 막기)를 제시했다.
  - 5번: 상태가 `.loading`이 될 때마다 늘어나는 화면 쪽 식별자를 제안했다.
- **2차 평가** (웹 화면 제외 범위): 통과. 🟢로 App `body`에서 팩토리를 만드는 점, 줄 끝 공백이 나왔다.
- **웹 화면**
  - iOS 26의 SwiftUI `WebView`/`WebPage`를 소개했다. 최소 버전이 iOS 17.0이라 `UIViewRepresentable`로 감싸는 방식(A)을 권했다.
  - 골격: AI가 [RepoWebView.swift](../../GithubSearch/Presentation/RepoWeb/RepoWebView.swift)와 [WebKitView.swift](../../GithubSearch/Presentation/RepoWeb/WebKitView.swift)를 `TODO(구현)`와 함께 만들었다. iOS 26 `WebView` 타입과 겹치지 않게 이름을 `WebKitView`로 지었다.
  - 이동 구조: Coordinator 방식(경로 소유, `SearchRoute`, 결과 화면에는 클로저 전달)과 Coordinator 없이 이동하는 방법 세 가지를 비교했다. 사용자는 기본 `NavigationLink`로 진행하고 개선은 별도 이슈로 미뤘다.
  - 웹 화면 구현(페이지 로드, `WKNavigationDelegate`, 로딩 표시)과 행 push 연결은 사용자가 했다.
  - 3차 평가: 통과(🔴 없음). 🟡 실패 콜백에서 로딩 표시가 안 멈춤, 로딩 표시 제약이 쌓일 수 있음, 남은 TODO와 주석 처리된 코드.
  - 로딩 표시 구조 질문: `makeUIView`에서 한 번만 붙이고, Coordinator는 `weak` 참조로 시작·정지만 하는 구조를 권했다.
- **P10 문제(시뮬레이터에서 재현)**
  - 원인: 검색창이 활성인 채로 push하면 시스템이 검색 상태를 끝낸다. 그러면 `onChange(isSearchPresented)`가 `.cancel`을 보내 결과 모드가 풀린다.
  - AI가 후보 A를 권했다. `취소`는 시스템이 검색어를 먼저 비우므로 `.queryChanged("")`로 S14가 그대로 성립한다는 근거였다.
  - 사용자가 코드를 고쳤고, AI가 계획 문서를 고쳤다(사용자 요청).
    - 짝 문서 6절 `취소` 행: 화면은 `.cancel`을 보내지 않음
    - 결과 문서 P10: 검색 상태 종료를 취소로 보지 않음
    - 두 문서의 변경 이력
- **4차 평가**: 수정 필요(남은 정리 항목). 🟢 5로 "화면의 실제 취소 경로(결과 모드에서 `.queryChanged("")`)를 검증하는 테스트가 없음"이 나왔다. AI가 [SearchViewModelTests.swift](../../GithubSearchTests/Presentation/SearchViewModelTests.swift)에 `queryClearedInResultMode_showsRecentModeWithLatestSearches`를 추가했다(사용자 요청).
- **5단계 전체 평가**: "수정 필요"
  - 🔴 웹 화면 페이지 로딩 표시가 계획 1절 "범위 밖"과 충돌
  - 🟡 짝 문서 8절에 새 테스트 항목 없음
  - 🟢 App 팩토리 생성 위치, 줄 끝 공백
  - AI가 계획 문서를 고쳤다(사용자 결정 (b)).
    - 결과 문서 1절 범위 밖에서 로딩 표시를 뺌
    - 2절 WebView 행, 8절 사람 확인 항목 추가
    - 짝 문서 8절에 테스트 항목 추가
    - 변경 이력
  - 🟢 App 팩토리 건은 사용자 요청에 따라 AI 메모리에 "코드 정리 이슈" 항목으로 저장했다.
- **마무리**
  - AI가 사람 확인 보고에 따라 AC 표를 갱신했다. AC2-30은 AC2-25~27 확인 전까지 "대기"로 되돌렸다.
  - AC2-25·27 재현 방법을 안내했다(요청 한도 초과, 네트워크 차단).
  - AC2-26은 (가) 프록시로 확인, (나) 자동 테스트로 대신하기를 제시했다.
  - 계획 10절 5단계와 AC2-01~30을 "완료"로 표시했다.
  - 커밋 계획(코드 2개, 문서 1개)과 PR 본문 초안을 썼다.

## 내 판단

| 항목                   | AI 제안                                                  | 결정                             | 이유                                          |
| -------------------- | ------------------------------------------------------ | ------------------------------ | ------------------------------------------- |
| 결과 ViewModel 생성 구조   | 몇 가지 구조 제시                                             | 팩토리(컨테이너) 객체                   | SearchViewModel과의 통일성                       |
| 팩토리 구현 공개 범위         | App에 구현 struct                                         | 수정: `private`으로 변경             | 외부에서 접근하지 않음                                |
| 평가 범위                | 웹 화면 포함 전체                                             | 수정: 결과 화면만 먼저 평가               | "웹 화면 연결은 별도의 커밋으로 진행할 예정"                  |
| `@ObservedObject` 변경 | 실제 버그이므로 `@StateObject`로 되돌리고 팩토리 호출을 autoclosure 안으로  | 수용                             | 잘못된 방법으로 수정이 되어 반영                          |
| 웹뷰 방식                | (A) `UIViewRepresentable` (B) iOS 26 `WebView` + 버전 분기 | 수용: A                          | 타겟이 iOS 17이라 하위 버전에서 사용하기 위함                |
| 화면 이동 구조             | Coordinator(경로 소유) 또는 Coordinator 없는 방법 3가지            | 기본 `NavigationLink`, 개선은 별도 이슈 | "일단은 기본 구조로 이어가고 별도의 이슈에서 코드 개선 작업을 이어갑니다." |
| 로딩 표시 구조             | `makeUIView`에서 한 번만 붙이고 Coordinator는 `weak` 참조         | 수용                             | (이유: 작성 필요)                                 |
| P10 처리               | 후보 A: `onChange(isSearchPresented)` 삭제, 취소는 검색어 비움으로   | 수용                             | 시뮬레이터에서 실제로 재현됨("P10 위험은 실제로 발생하고 있네요.")    |
| 화면 취소 경로 테스트         | 결과 모드 `.queryChanged("")` 테스트 추가                       | 수용                             | AI가 제시한 문제가 발생                              |
| 웹 화면 로딩 표시(계획 범위 밖)  | (a) 삭제 (b) 계획을 고쳐 유지                                   | (b)                            | 로딩 중을 사용자에게 알리기 위함                          |
| App에서 팩토리를 한 번만 만들기  | 선택 사항으로 제안                                             | 미룸: 코드 정리 이슈                   | "이건 코드 정리 이슈에서 수정합니다."                      |
| AC2-26 사람 확인         | (가) 프록시로 확인 (나) 자동 테스트로 대신함(추천)                        | (나)                            | 일정에 맞추기 위함                                  |

## 검증

- **빌드:** AI는 변경마다 `build-for-testing`만 실행했다. 평가 에이전트도 매번 따로 빌드했다. 최종 테스트 빌드는 성공했고, 앱 코드 경고는 0건이었다.
- **단위 테스트:** 사용자가 Xcode에서 실행했다. iOS 26.0 iPhone 17 Pro와 iOS 17.2 iPhone 15 Pro에서 모두 통과했다(AC2-30). AI는 테스트를 실행하지 않았다.
- **3절 점검:** 이 문서 6개와 짝 문서 3개 모두 통과했다(평가 에이전트 확인).
- **독립 평가:** `implementation-reviewer` 5회
  - 1차: 수정 필요(웹 화면 없음)
  - 2차: 결과 화면 통과
  - 3차: 웹 화면 통과
  - 4차: 정리 항목 남음
  - 전체: 수정 필요(🔴 로딩 표시 범위). 계획 수정으로 해결했고, 재평가는 하지 않았다.
- **사람 확인 (두 시뮬레이터):** 사용자가 계획 8절 항목과 짝 문서 회귀 항목을 확인했다.
  - 해당 AC: AC1-03, AC1-11, AC2-29
  - AC2-25는 요청 한도 초과로, AC2-27은 네트워크 차단으로 확인했다.
  - AC2-26은 재현 수단이 없어 자동 테스트와 같은 화면 경로(AC2-24·25)로 대신했다(사용자 결정).
- **AI가 틀렸거나 놓쳤다가 바로잡힌 것**
  - **사용자 코드 덮어씀:** 결과 화면을 연결하면서, 사용자가 작성 중이던 `SearchView`의 임시 코드(`<#…#>`, `state.query` 사용)를 AI가 덮어썼다. AI가 그 사실을 알리고 `submission.keyword`를 쓰도록 했다.
  - **`.id(items.count)` 한계:** AI가 처음 고친 방식은 항목 수가 그대로인 경우(다음 페이지 실패 후 다시 시도)에 같은 id가 되는 한계가 있었다. 1차 평가에서 지적됐다.
  - **로딩 표시 범위 안내 누락:** 웹 화면 로딩 표시를 안내할 때, AI는 계획 1절이 "WebView 안의 페이지 로딩 표시"를 범위 밖으로 정해 둔 것을 알리지 않았다. 5단계 전체 평가에서 🔴로 지적됐고, 사용자 결정으로 계획을 고쳤다.
  - **P10 위험:** 1차 평가에서 위험으로만 지적됐고, 웹 화면을 붙인 뒤 시뮬레이터에서 실제로 재현됐다.
