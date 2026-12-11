# 화면 이동·의존성 전달 구조 리팩토링 계획

> 관련 문서: [search-screen-plan.md](search-screen-plan.md)(검색 화면), [search-result-plan.md](search-result-plan.md)(검색 결과). 두 문서의 10절 단계가 모두 끝난 상태에서 시작한다.

## 0. 진행 방식
- 10절의 단계를 순서대로 하나씩 진행한다. 한 단계의 확인 기준을 모두 통과해야 다음 단계로 넘어간다.
- 각 단계는 테스트를 먼저 쓰고, 실패를 확인한 뒤 구현한다. 단위 테스트 대상이 없는 단계(2단계 View·App 연결, 3단계 문서 갱신)는 확인 기준의 빌드·전체 테스트·사람 확인으로 대신한다.
- 기능 동작은 바꾸지 않는다. 바뀌는 것은 구조와 1절에 적은 것뿐이다. 계획에 없는 화면·기능·계약·외부 의존을 추가하지 않는다. 필요하면 멈추고 계획 수정을 제안한다.
- 모호하면 추측하지 않고 질문한다. 경고·오류를 덮지 않고 원인을 보고한다.
- `project.pbxproj`를 직접 편집하지 않는다. 설정 변경이 필요하면 "(나)" 작업으로 사람에게 요청한다.
- 커밋·브랜치·PR은 사람이 한다(나). AI는 커밋 메시지만 제안한다.
- AI 활용 기록은 단계마다 `/prompt-log`로 `docs/prompts/`에 남긴다.
- 단계 진행(테스트 작성, 구현 담당, 평가, 완료 표시)과 AI의 빌드 확인 방법은 `CLAUDE.md`의 "작업 흐름"과 "빌드 확인"을 따른다.

## 1. 목표와 범위

요구사항 출처: GitHub 이슈 [#29 화면 이동·의존성 전달 구조 리팩토링](https://github.com/Key5771/GithubSearch/issues/29), 이 문서 2절의 사용자 결정

### 필수
| ID | 요구사항 (이슈 원문 요지) |
|---|---|
| R1 | 결과 ViewModel 팩토리를 앱에서 한 번만 생성한다. 지금은 `GithubSearchApp.body`가 평가될 때마다 팩토리와 네트워크 클라이언트가 새로 만들어진다. 앱 수명 동안 하나를 유지한다 |
| R2 | 화면 이동을 Coordinator에 위임한다. View는 이동 의도만 알리고, 어떤 화면으로 어떻게 이동할지는 Coordinator가 정한다 |
| R3 | ViewModel 전달 방식을 바꾼다. `SearchView`·`SearchResultView`가 `@autoclosure` 클로저로 받던 ViewModel을, View 밖에서 만들고 소유한 객체로 받는다 |
| R4 | Coordinator 단위 테스트를 추가한다 (사용자 결정) |
| R5 | 두 계획 문서의 관련 절(결과 ViewModel 생성 수단, 디렉터리 구조, 화면 전환)과 README의 구조 설명을 바뀐 구조에 맞게 고친다 |
| R6 | 결과 행 오른쪽의 이동 화살표를 표시하지 않는다 (사용자 결정. Coordinator 호출로 바꾸면서 생기는 화면 변경) |
| R7 | `SearchViewModel`도 팩토리로 만든다. 결과 ViewModel 팩토리와 같은 형태(App의 프로토콜과 구현)로 둔다 (사용자 결정) |

### 유지해야 하는 동작 (이슈 원문)
| ID | 동작 | 근거 |
|---|---|---|
| K1 | 같은 검색어를 다시 제출해도 결과 ViewModel을 새로 만들고 1페이지부터 검색한다 | 짝 문서 S10 |
| K2 | 웹 화면으로 이동해도 결과 ViewModel과 진행 중인 요청, 목록, 스크롤 위치가 유지된다 | 결과 문서 P10 |
| K3 | 결과 영역을 벗어나면(새 제출, 결과 모드 이탈) 결과 ViewModel이 버려지고 진행 중인 요청이 취소된다 | 결과 문서 P11 |
| K4 | 웹 화면 push 때 검색 결과 모드가 풀리지 않는다 | 커밋 `dbeec90` |
| K5 | `취소`는 최근 검색 모드로 돌아간다 | 짝 문서 S14 |
| K6 | Presentation은 구체 UseCase·Repository를 만들지 않는다 | 두 문서 3절 |

### 범위 밖
- `.cancel` 경로 복원(검색 상태 종료 시 `path`로 push 여부를 판단해 `.cancel`을 보내는 것). 지금 방식(검색어 비움으로 취소)을 유지한다 (사용자 결정)
- `SearchViewModel`·`SearchResultViewModel`의 상태·동작·규칙 변경
- `@Observable`(Observation) 전환
- 딥링크, 새 화면, 웹 화면 기능 변경
- UI 테스트(XCUITest) 작성

## 2. 기술 결정

| 항목 | 결정 | 이유 |
|---|---|---|
| Coordinator 구현과 소유 | App 계층의 `AppCoordinator` 하나가 두 화면의 Coordinator 프로토콜을 모두 구현한다. `GithubSearchApp`이 앱 수명 동안 하나를 소유한다 | 사용자 결정. 화면 조립과 이동 경로를 App 한 곳에서 정한다 |
| Coordinator 프로토콜 | 화면마다 Presentation에 둔다. 검색 화면은 `SearchCoordinator`(결과 모드에서 보여 줄 결과 화면), 결과 화면은 `SearchResultCoordinator`(저장소 웹 화면으로 이동) | 사용자 결정. 화면은 전환 의도만 정의하고 대상 화면·방식은 App이 정한다. 검색 화면 → 결과 화면은 push가 아니라 같은 화면 안의 영역 교체이므로 "결과 화면 제공"으로 정의한다 |
| 결과 화면 제공 형태 | `SearchCoordinator`는 결과 화면 타입을 `associatedtype`으로 둔다 | 타입 지우기(`AnyView`) 없이 App이 결과 화면을 정한다. 검색 화면은 결과 ViewModel·결과 Coordinator 타입을 몰라도 된다 |
| 내비게이션 스택 | 스택과 이동 경로(`path`)는 `AppCoordinator`가 갖고, 스택과 경로별 목적지 화면은 App이 구성한다. 이동 경로 타입 `AppRoute`는 App에 둔다 | 사용자 결정. 경로는 Coordinator 구현이 정한다. 도메인 모델 `GitHubRepo`에 `Hashable`을 더하지 않는다 |
| ViewModel 전달 | 두 View는 만들어진 ViewModel 객체를 받는다. 객체의 수명은 View가 아니라 소유자가 정한다 | 사용자 결정(R3) |
| ViewModel 소유 | `SearchViewModel`은 `AppCoordinator`가 생성될 때 팩토리로 한 번 만들어 앱 수명 동안 소유한다. 결과 ViewModel은 `AppCoordinator`가 제출별로 만들어 그 제출이 결과 모드에 있는 동안만 보관한다 | 사용자 결정. K1·K3을 SwiftUI 수명 관리가 아니라 테스트할 수 있는 코드로 보장한다 |
| 결과 모드 이탈 감지 | `AppCoordinator`가 `SearchViewModel`의 상태 변화를 구독한다 | 사용자 결정. View에 의존하지 않고 단위 테스트로 확인할 수 있다 |
| ViewModel 팩토리 | 두 ViewModel 모두 App의 팩토리 프로토콜로 만든다. `SearchViewModelFactory`를 새로 두고, `SearchResultViewModelFactory`는 Presentation에서 App으로 옮긴다(2단계). 기존 `DefaultSearchResultViewModelFactory`는 유지하고 `SearchViewModel`용 구현을 더한다 | 사용자 결정. 두 ViewModel의 생성 방식을 같게 한다. 리팩토링 뒤 팩토리를 쓰는 곳은 `AppCoordinator`뿐이고, 테스트는 이 자리에 가짜 팩토리를 넣는다 |
| 의존성 조립 | `AppAssembly`는 ViewModel을 구성하는 데 필요한 의존성(UseCase, Repository, 네트워크 클라이언트)을 만들어 둔다. 팩토리 구현은 ViewModel을 만들 때 `AppAssembly`의 의존성을 쓴다. `AppAssembly`와 두 팩토리 구현, `AppCoordinator`는 앱 수명 동안 하나씩 만든다 | 사용자 결정. 구체 타입 생성을 한 곳에 모으고, 팩토리는 ViewModel 생성만 맡는다 |
| 결과 행 선택 | 결과 행은 버튼으로 `SearchResultCoordinator`에 저장소를 알린다. 행 오른쪽의 이동 화살표는 표시하지 않는다 | 사용자 결정. 화면은 이동 대상 화면을 만들지 않는다. 예시 이미지(example-2.png)의 행에도 화살표가 없다 |
| 상태 관리 형태 | `AppCoordinator`는 `ObservableObject` + `@Published`. 화면이 관찰하는 `AppCoordinator`의 상태는 `path`뿐이다. 결과 ViewModel 보관은 관찰 대상이 아니며, `resultViewModel(for:)` 호출은 화면 갱신을 일으키지 않는다. 두 ViewModel의 형태(`ObservableObject`, State/Action)는 그대로 | 프로젝트의 기존 형태와 맞춘다. 결과 ViewModel은 화면을 그리는 중에 요청되므로, 보관 상태가 바뀌어도 다시 그리기를 일으키지 않아야 한다 |
| 테스트 | Swift Testing. `AppCoordinator`를 App 계층 테스트로 검증한다 | 사용자 결정(R4) |

### 이름 규칙
- 프로젝트 `GithubSearch`, 앱 타깃 `GithubSearch`, 단위 테스트 타깃 `GithubSearchTests`, 스킴 `GithubSearch`.
- Coordinator 프로토콜은 `<화면 이름>Coordinator`, App 구현은 `AppCoordinator`.
- 테스트 더블은 테스트 타깃에만 둔다.

## 3. 디렉터리 구조와 의존 규칙

두 계획 문서 3절 구조에서 바뀌는 부분만 적는다.
```
GithubSearch/
├── App/                     # @main, AppAssembly(의존성 조립), AppCoordinator, AppRoute, SearchViewModelFactory·SearchResultViewModelFactory(프로토콜·구현)
└── Presentation/
    ├── Search/              # + SearchCoordinator(프로토콜)
    └── SearchResult/        # + SearchResultCoordinator(프로토콜), - SearchResultViewModelFactory
GithubSearchTests/
├── App/                     # AppCoordinator 테스트
└── TestDoubles/             # + 가짜 검색 ViewModel 팩토리, 가짜 결과 ViewModel 팩토리
```

### 의존 방향
두 문서와 같다: `App → Presentation → Domain ← Data`, App은 Data의 구체 타입을 생성한다.
- Presentation은 App 타입(`AppCoordinator`, `AppRoute`, 팩토리)을 참조하지 않는다. Coordinator 프로토콜만 안다.
- Presentation은 내비게이션 스택을 만들거나 이동 대상 화면을 직접 만들지 않는다.
- 저장소 웹 화면(`RepoWebView`)은 Presentation에 그대로 두고, App이 경로에 맞춰 만든다.

### 점검 방법 (단계마다)
단계별 "3절 점검"은 아래 항목과 두 계획 문서 3절 점검을 모두 포함한다.
- `grep -rn "AppCoordinator\|AppRoute\|SearchViewModelFactory" GithubSearch/Presentation` 결과가 없다.
- `grep -rn "SearchResultViewModelFactory" GithubSearch/Presentation` 결과가 없다. (2단계부터. 1단계 동안은 팩토리 프로토콜이 Presentation에 남아 있다)
- `grep -rn "NavigationLink\|NavigationStack\|navigationDestination" GithubSearch/Presentation` 결과가 없다. (2단계부터)
- `grep -rn "@autoclosure" GithubSearch/Presentation` 결과가 없다. (2단계부터)

## 4. 계층별 내용

### Presentation (화면이 정의하는 전환)
```swift
protocol SearchCoordinator: AnyObject {
    associatedtype ResultView: View
    /// 결과 모드에서 보여 줄 결과 화면. 현재 결과 모드의 제출이면 같은 결과 ViewModel로 만든다 (C1)
    func resultView(for submission: SearchSubmission) -> ResultView
}

protocol SearchResultCoordinator: AnyObject {
    /// 결과 행 선택. 저장소 웹 화면으로 이동한다
    func showRepository(_ repo: GitHubRepo)
}
```
- `SearchView`는 `SearchViewModel` 객체와 `SearchCoordinator`를 받는다. 결과 모드에서는 Coordinator가 준 결과 화면을 보여 준다.
- `SearchResultView`는 `SearchResultViewModel` 객체와 `SearchResultCoordinator`를 받는다.
- 두 View는 받은 ViewModel을 보관하지 않고 관찰만 한다. 수명은 소유자(`AppCoordinator`)가 정한다.

### App
```swift
protocol SearchViewModelFactory {
    func makeSearchViewModel() -> SearchViewModel
}

protocol SearchResultViewModelFactory {
    func makeSearchResultViewModel(keyword: String) -> SearchResultViewModel
}

enum AppRoute: Hashable {
    case repoWeb(name: String, url: URL)
}

final class AppCoordinator: ObservableObject, SearchCoordinator, SearchResultCoordinator {
    @Published var path: [AppRoute]
    let searchViewModel: SearchViewModel
    init(searchViewModelFactory: SearchViewModelFactory, resultViewModelFactory: SearchResultViewModelFactory)
    /// 제출에 해당하는 결과 ViewModel. 결과 화면 제공과 테스트가 함께 쓴다
    func resultViewModel(for submission: SearchSubmission) -> SearchResultViewModel
}
```
- `path`는 처음에 비어 있다.
- `GithubSearchApp`은 `AppCoordinator`를 앱 수명 동안 하나 소유하고, 그 `path`로 내비게이션 스택을 구성한다. `AppRoute.repoWeb`의 목적지는 `RepoWebView`(`name`, `url`)다.
- 구체 타입(Default UseCase, Repository, API 클라이언트)은 `AppAssembly`에서만 만든다. 팩토리 구현은 `AppAssembly`가 만든 의존성으로 ViewModel을 만든다.

## 5. 화면 구성과 전환

화면 구성과 표시 내용은 두 계획 문서 5절과 같다. 아래만 바뀐다.

| 영역 | 내용 |
|---|---|
| 결과 목록 행 | 썸네일, 제목 `name`, 설명 `ownerLogin`. 행 오른쪽 이동 화살표는 없다. 행 전체를 누를 수 있다 |

| 어디서 | 무엇을 하면 | 결과 |
|---|---|---|
| 검색 화면 | 결과 모드가 됨 | `SearchCoordinator`가 그 제출의 결과 화면을 준다 |
| 결과 목록 | 행 선택 | `SearchResultCoordinator.showRepository` → 저장소 웹 화면으로 push (`name`, `htmlURL`) |
| 저장소 웹 화면 | 뒤로 가기 | 결과 목록 (스크롤 위치·불러온 목록 유지) |

## 6. 상태 처리

### 동작 규칙
- C0. `searchViewModel`은 `AppCoordinator`가 생성될 때 `SearchViewModelFactory`로 한 번 만들어지고, 앱 수명 동안 같은 객체다 (R7).
- C1. `resultViewModel(for:)`는 같은 제출(`SearchSubmission.id`)에 대해 같은 객체를 돌려준다. 팩토리는 그 제출에 대해 한 번만 불리고, 받는 검색어는 제출의 `keyword`다. 보관하는 결과 ViewModel은 `searchViewModel`의 현재 결과 모드 제출에 대한 것 하나뿐이다. 현재 결과 모드의 제출이 아닌 제출로 요청하면 새로 만들어 돌려주되 보관하지 않는다.
- C2. 다른 제출(같은 검색어 재제출 포함)로 모드가 바뀐 `send` 호출이 끝났을 때, 이전 결과 ViewModel을 보관하지 않는다. 다른 곳에서 참조하지 않으면 해제되고 진행 중인 요청이 취소된다. 새 제출의 결과 ViewModel은 그 제출로 처음 요청될 때 만든다 (K1, K3).
- C3. `searchViewModel`의 모드가 결과 모드가 아니게 되면(최근 검색, 자동완성), 그 `send` 호출이 끝났을 때 보관 중인 결과 ViewModel이 없다 (K3).
- C4. `path`에 경로가 추가돼도 결과 모드가 그대로면 결과 ViewModel은 같은 객체로 유지된다 (K2, K4).
- C5. `showRepository(_:)`를 부르면 `path` 끝에 `.repoWeb(name: repo.name, url: repo.htmlURL)`가 하나 추가된다.
- C6. `AppAssembly`가 만든 의존성(네트워크 클라이언트 포함)과 두 팩토리 구현은 앱 수명 동안 하나다. App 본문이 다시 평가돼도 새로 만들지 않는다 (R1).
- C7. 결과 화면은 같은 제출 동안 유지되고, 다른 제출이 오면 화면 상태(스크롤 위치, 하단 로딩 표시)도 처음부터 시작한다 (K1).
- C8. `취소`, 검색어 입력·제출·선택, 최근 검색어 삭제 등 검색 화면 동작은 짝 문서 6절 규칙 그대로다 (K5).

## 7. 동시성 규칙
실제 빌드 설정은 두 문서 7절과 같다(Swift 6 언어 모드, 앱 타깃 기본 격리 MainActor, Approachable Concurrency, 최소 배포 버전 iOS 17.0).

| 대상 | 격리 | 이유 |
|---|---|---|
| `SearchCoordinator`, `SearchResultCoordinator` | MainActor (기본 격리) | 화면에서 부른다 |
| `AppCoordinator`, `AppRoute`, 팩토리 | MainActor (기본 격리) | 화면 상태와 ViewModel을 다룬다 |

- 상태 구독은 MainActor 안에서 동기로 반영된다(C3의 "`send` 호출이 끝났을 때").
- 금지: `@preconcurrency import`, `nonisolated(unsafe)`, `@unchecked Sendable`, `DispatchQueue.main.async`, `Task.detached`로 경고를 피하는 것. 경고가 나면 원인을 보고한다.
- 테스트 타깃은 기본 격리가 nonisolated다. `AppCoordinator`를 다루는 테스트 스위트는 MainActor에 격리한다.

## 8. 테스트

### App — `AppCoordinator`
- 테스트 더블: `SearchViewModelFactory`는 기존 `RecentSearchUseCase` Fake로 `SearchViewModel`을 만들고 호출 횟수를 기록하는 가짜 팩토리로, `SearchResultViewModelFactory`는 요청받은 검색어를 기록하고 결과 ViewModel을 만들어 돌려주는 가짜 팩토리로 대체한다. 결과 ViewModel의 UseCase는 기존 Fake를 쓰며 실제 네트워크를 쓰지 않는다.
- 가짜 결과 팩토리는 만든 ViewModel을 참조로 잡지 않는다. 해제 검증이 이것에 의존한다.
- 생성 직후 `path`가 비어 있고, 검색 ViewModel 팩토리가 한 번 불렸으며 `searchViewModel`이 그 팩토리가 만든 객체다 (C0)
- 결과 모드에서 그 제출로 두 번 요청하면 같은 객체이고, 팩토리는 한 번 불리며 받은 검색어가 제출의 `keyword`다 (C1)
- 같은 검색어를 다시 제출하면, 그 `send`가 끝났을 때 이전 객체가 해제되고, 새 제출로 요청하면 새 객체가 온다 (C2, K1, K3)
- 결과 모드에서 검색어를 비우면 보관하던 결과 ViewModel이 해제된다 (C3, K3, K5)
- 결과 모드에서 검색어를 바꿔 자동완성 모드가 되면 보관하던 결과 ViewModel이 해제된다 (C3)
- `showRepository`를 부르면 `path`가 `[.repoWeb(name:url:)]`이고 값이 저장소의 `name`, `htmlURL`이다 (C5)
- `showRepository` 뒤에도 같은 제출의 결과 ViewModel은 같은 객체다 (C4, K2)
- 결과 모드가 아닐 때 제출로 요청하면 결과 ViewModel을 돌려주지만 보관하지 않아, 테스트가 참조를 놓으면 해제된다 (C1)
- "해제된다"는 테스트가 들고 있던 약한 참조가 `nil`이 되는 것으로 확인한다. 진행 중인 요청이 취소되는 것은 결과 문서 P11 테스트가 이미 확인한다

### 기존 테스트
- 두 계획 문서의 단위 테스트는 수정 없이 모두 통과한다. 기존 테스트는 수정하지 않는다.

### 사람이 시뮬레이터에서 확인
아래 항목은 iOS 26.0(iPhone 17 Pro)과 iOS 17.2(iPhone 15 Pro) 두 시뮬레이터에서 확인한다.
- 같은 검색어를 다시 제출하면 목록이 맨 위, 1페이지부터 다시 시작한다 (K1, C7)
- 목록을 중간까지 내린 뒤 행을 눌러 웹 화면을 열고 돌아오면, 목록·스크롤 위치가 그대로이고 첫 페이지 로딩이 다시 나오지 않는다 (K2)
- 다음 페이지 로딩 중에 웹 화면을 열었다가 돌아오면, 그사이 도착한 페이지가 목록에 반영돼 있다 (K2)
- 결과 표시 중 새 검색어를 제출하면 이전 결과가 섞이지 않는다 (K3)
- 검색창이 활성인 채로 행을 눌러 웹 화면으로 갔다 돌아와도 결과 모드와 검색어가 그대로다 (K4)
- `취소`를 누르면 검색창이 비고 최근 검색 모드가 되며, 방금 검색한 검색어가 맨 앞에 있다 (K5)
- 결과 행에 이동 화살표가 없고, 행 어디를 눌러도 웹 화면이 열리며 제목이 저장소 `name`이다 (R6)
- 두 계획 문서 8절의 사람 확인 항목이 리팩토링 전과 같은 결과다

## 9. 빌드·테스트 명령
```bash
xcodebuild build -project GithubSearch.xcodeproj -scheme GithubSearch \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.0'

xcodebuild test -project GithubSearch.xcodeproj -scheme GithubSearch \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.0' \
  -only-testing:GithubSearchTests

xcodebuild test -project GithubSearch.xcodeproj -scheme GithubSearch \
  -destination 'platform=iOS Simulator,name=iPhone 15 Pro,OS=17.2' \
  -only-testing:GithubSearchTests
```
- 테스트 실행과 앱 실행은 사람이 한다(나).

## 10. 구현 순서

| 단계 | 작업 | 확인 기준 | 상태 |
|---|---|---|---|
| 1 | `SearchCoordinator`, `SearchResultCoordinator`, `SearchViewModelFactory`, `AppRoute`, `AppCoordinator` 선언 → 8절 App 테스트와 가짜 팩토리 두 개 작성(실패 확인) → `AppCoordinator` 구현. 이 단계의 `resultView(for:)`는 지금 형태의 `SearchResultView`에 결과 ViewModel 객체를 넘겨 돌려준다. `SearchResultViewModelFactory`는 아직 Presentation에 둔다 | `AppCoordinator` 테스트 통과, 기존 단위 테스트 전체 통과, 빌드 경고 없음, 3절 점검(1단계 항목) 통과 | 완료 |
| 2 | View·App 연결: `SearchResultViewModelFactory`를 App으로 이동, `AppAssembly`를 의존성 조립 역할로 정리, 기존 `DefaultSearchResultViewModelFactory` 유지·`SearchViewModel` 팩토리 구현 추가, 두 View가 ViewModel 객체와 Coordinator를 받도록 변경, 내비게이션 스택·경로별 목적지를 App으로 이동, 결과 행을 Coordinator 호출로 변경(화살표 없음), `GithubSearchApp`이 `AppCoordinator`를 소유하고 팩토리·네트워크 클라이언트를 한 번만 생성 | 빌드 성공, 전체 단위 테스트 통과, 빌드 경고 없음, 3절 점검(전체) 통과, iOS 17.2 시뮬레이터에서도 단위 테스트 통과, 8절 "사람이 시뮬레이터에서 확인" 항목을 두 시뮬레이터에서 (나)가 확인, 코드 리뷰: `AppAssembly`의 의존성·팩토리 구현·`AppCoordinator`는 `GithubSearchApp`이 앱 수명 동안 하나 소유하는 경로에서만 만들고, `GithubSearchApp.body`에서는 만들지 않는다(R1) | 대기 |
| 3 | 두 계획 문서 갱신: 결과 문서 2절 WebView 행, 3절 트리, 5절 목록 행·전환표, 6절 결과 ViewModel 생성 수단 문장, 짝 문서 3절 트리·5절, 두 문서 변경 이력에 이 계획을 가리키는 한 줄, `README.md`의 구조·설계 설명(App 트리의 `AppAssembly` 설명, 결과 ViewModel 팩토리 주입, ViewModel 보관 방식, 결과 화면과 내비게이션 스택의 위치, 테스트 폴더) | 두 문서와 README의 해당 부분이 코드와 이 계획에 맞다, 기존 AC 문서(`search-screen-ac.md`, `search-result-ac.md`)의 근거 열이 갱신된 절과 맞다(`implementation-reviewer` 확인) | 대기 |

## 부록

### A. 요구사항 추적표
| ID | 요구사항(원문 요지) | 반영 위치(절·타입·필드) | 테스트 | 단계 |
|---|---|---|---|---|
| R1 | 팩토리를 앱에서 한 번만 생성 | 2절 ViewModel 팩토리·의존성 조립, 4절 App, 6절 C6 | 10절 2단계 코드 리뷰 기준 (App 본문 재평가는 단위 테스트 대상이 아님) | 2 |
| R2 | 화면 이동을 Coordinator에 위임 | 2절 Coordinator·결과 행 선택·내비게이션 스택, 4절 `SearchResultCoordinator`·`AppRoute`, 5절, 6절 C5 | App: C5 / 3절 점검 / 사람 확인 | 1, 2 |
| R3 | ViewModel을 객체로 전달, 생성·소유를 View 밖으로 | 2절 ViewModel 전달·소유, 4절 `SearchCoordinator`·`AppCoordinator.resultViewModel(for:)`, 6절 C1~C3 | App: C1, C2, C3 / 3절 점검(`@autoclosure`) | 1, 2 |
| R4 | Coordinator 단위 테스트 | 8절 App | App 테스트 전부 | 1 |
| R5 | 두 계획 문서와 README 갱신 | 10절 3단계 | 리뷰 확인 | 3 |
| R6 | 결과 행 화살표 제거 | 2절 결과 행 선택, 5절 결과 목록 행 | 사람 확인 | 2 |
| R7 | `SearchViewModel` 팩토리 분리 | 2절 ViewModel 소유·팩토리, 4절 `SearchViewModelFactory`·`AppCoordinator.init`, 6절 C0 | App: C0 | 1, 2 |
| K1 | 재제출 시 새 결과 ViewModel, 1페이지부터 | 6절 C2, C7 | App: C2 / 사람 확인 | 1, 2 |
| K2 | 웹 화면 이동 시 ViewModel·요청·목록·스크롤 유지 | 6절 C4 | App: C4 / 사람 확인 | 1, 2 |
| K3 | 결과 영역 이탈 시 ViewModel 해제·요청 취소 | 6절 C2, C3 | App: C2, C3 (취소 자체는 결과 문서 P11 테스트) / 사람 확인 | 1, 2 |
| K4 | push 때 결과 모드 유지 | 6절 C4, 1절 범위 밖(`.cancel` 복원 안 함) | App: C4 / 사람 확인 | 2 |
| K5 | `취소`는 최근 검색 모드 | 6절 C8 | 기존 짝 문서 테스트, App: C3(검색어 비움) / 사람 확인 | 2 |
| K6 | Presentation은 구체 UseCase·Repository를 만들지 않음 | 3절 의존 방향·점검 | 3절 점검 | 1, 2 |

### B. 요구사항 안의 불일치
- 이슈는 "화면 이동을 Coordinator에 위임"이라고 하지만, 검색 화면 → 결과 화면은 push가 아니라 같은 화면 안의 영역 교체다. 그래서 `SearchCoordinator`는 이동이 아니라 "결과 모드에서 보여 줄 결과 화면 제공"으로 정의한다 (사용자 결정).

### C. 열린 질문
- 없음.

### D. 변경 이력
| 날짜 | 내용 |
|---|---|
| 2026-12-11 | 최초 작성 (이슈 #29, 사용자 결정: App 소유 `AppCoordinator`, 화면별 Coordinator 프로토콜, ViewModel 객체 전달, 상태 구독으로 결과 모드 이탈 감지, `.cancel` 복원 안 함, Coordinator 테스트 추가, 결과 행 화살표 없음, 팩토리 프로토콜 App으로 이동) |
| 2026-12-11 | plan-reviewer 지적 반영: 결과 ViewModel 팩토리 이동을 2단계로 옮기고 1단계 `resultView(for:)` 형태 명시, 3절 점검에 단계 표시(🔴 1), C2 해제 시점을 `send` 기준으로 명시(🟡 2), 3단계에 README 갱신 추가(🟡 3), 1절에 R6 결과 행 화살표 제거 추가(🟡 4), 8절 기존 테스트 문장 정리(⚪ 5). 사용자 결정으로 R7 `SearchViewModel` 팩토리 분리 추가(2·3·4·6·8·10절, C0) |
| 2026-12-11 | plan-reviewer 재평가(승인) 권장 사항 반영: `AppAssembly`는 의존성 조립, 팩토리 구현은 그 의존성으로 ViewModel 생성(2·3·4절, 사용자 결정), 2단계 작업 문구를 기존 구현 유지로 수정, R1 코드 리뷰 기준을 2단계 확인 기준에 추가, `AppCoordinator`의 관찰 상태는 `path`뿐(2절), 현재 결과 모드가 아닌 제출 요청은 보관하지 않음(C1), README 갱신 항목 추가(3단계), 0절에 CLAUDE.md 작업 흐름 참조 추가 |
| 2026-12-11 | plan-reviewer 3차(승인) 반영: `resultView(for:)` 주석을 C1에 맞춤, C1 "보관하지 않음" 테스트 추가, 가짜 결과 팩토리는 ViewModel을 보관하지 않음(8절), 3단계 갱신 위치 정정(결과 문서 5절)과 기존 AC 근거 열 확인 추가 |
| 2026-12-11 | plan-reviewer 4차(승인) 반영: 8절 App 소절 제목에서 테스트 더블 설명을 규칙 문장으로 분리 |
