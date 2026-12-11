# GithubSearch

GitHub 저장소를 검색하는 iOS 앱입니다. SwiftUI로 만들었습니다.

- **검색 화면**
  - 검색어를 입력해 저장소를 검색합니다.
  - 최근 검색어를 최대 10개까지 날짜순으로 보여 주고, 하나씩 또는 전체를 지울 수 있습니다. 앱을 다시 실행해도 남아 있습니다.
  - 입력하는 동안 최근 검색어 가운데 일치하는 것을 자동완성으로 보여 줍니다. 자동완성 항목에는 검색한 날짜가 함께 나옵니다.
- **검색 결과 화면**
  - 총 결과 수와 저장소 목록(썸네일, 이름, 소유자)을 보여 줍니다.
  - 스크롤하는 도중에 다음 페이지를 미리 불러오고, 불러오는 동안 목록 아래에 로딩 표시가 나옵니다.
  - 저장소를 누르면 WebView로 그 저장소 페이지를 엽니다.

## 프로젝트 설정

### 개발 환경
| 항목 | 값 |
|---|---|
| Xcode | 26.0.1 (Swift 6.2) |
| 언어 모드 | Swift 6 (`SWIFT_VERSION = 6.0`) |
| 기본 격리 | MainActor (`SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, 앱 타깃) |
| 최소 배포 버전 | iOS 17.0 |
| UI | SwiftUI |

앱 타깃은 기본 격리가 MainActor입니다. 그래서 Domain·Data 타입에는 `nonisolated`를 직접 붙입니다([설계 > 동시성](#동시성) 참고). 단위 테스트 타깃은 기본 격리 설정이 없어 nonisolated가 기본입니다.

### 사용 패키지
Swift Package Manager로 추가했습니다. 패키지가 갱신되어도 빌드 결과가 달라지지 않도록 버전을 고정(Exact Version)했습니다.

| 패키지 | 버전 | 쓰는 곳 |
|---|---|---|
| [Alamofire](https://github.com/Alamofire/Alamofire) | 5.12.2 | Data 계층의 GitHub API 요청 |
| [Kingfisher](https://github.com/onevcat/Kingfisher) | 8.17.1 | Presentation 계층의 썸네일 이미지 로딩·캐시 |

### 빌드·테스트
Xcode에서 `GithubSearch.xcodeproj`를 열고 `GithubSearch` 스킴을 실행합니다. 패키지는 처음 열 때 자동으로 받아집니다.

명령줄에서 할 때는 다음과 같습니다.

```bash
# 빌드
xcodebuild build -project GithubSearch.xcodeproj -scheme GithubSearch \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.0'

# 단위 테스트
xcodebuild test -project GithubSearch.xcodeproj -scheme GithubSearch \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.0' \
  -only-testing:GithubSearchTests

# 최소 배포 버전에 가까운 런타임(iOS 17.2)에서 단위 테스트
xcodebuild test -project GithubSearch.xcodeproj -scheme GithubSearch \
  -destination 'platform=iOS Simulator,name=iPhone 15 Pro,OS=17.2' \
  -only-testing:GithubSearchTests
```

- 단위 테스트는 실제 네트워크에 요청하지 않습니다.
- iOS 17.0 시뮬레이터 런타임이 설치돼 있지 않아 17.2에서 대신 확인했습니다. 두 시뮬레이터(iOS 26.0 iPhone 17 Pro, iOS 17.2 iPhone 15 Pro)에서 모두 확인했습니다.
- GitHub 검색 API는 인증 없이 쓰면 분당 요청 수가 제한됩니다. 짧은 시간에 검색을 많이 하면 요청 한도 안내가 나올 수 있습니다.

## 프로젝트 구조

```
GithubSearch/
├── App/                     # @main, 의존성 조립(AppAssembly), AppCoordinator, AppRoute, ViewModel 팩토리
├── Domain/
│   ├── Entities/            # RecentSearch, GitHubRepo, GitHubRepoPage, SearchError, SearchPolicy
│   ├── Interfaces/          # Repository 프로토콜 (RecentSearchRepository, SearchRepository)
│   └── UseCases/            # UseCase 프로토콜과 기본 구현
├── Data/
│   ├── Persistence/         # UserDefaults 기반 최근 검색어 저장
│   ├── Network/             # GitHubAPI(엔드포인트 정의), GitHubAPIClient(Alamofire 요청·오류 매핑)
│   ├── DTOs/                # API 응답 DTO
│   └── Repositories/        # GitHubSearchRepository (DTO → Domain 변환)
└── Presentation/
    ├── Search/              # 검색 화면 View, SearchViewModel, SearchMode, SearchCoordinator
    ├── SearchResult/        # 결과 ViewModel·상태, SearchResultCoordinator
    │   └── View/            # 결과 화면 View, 목록 행
    ├── RepoWeb/             # 저장소 웹 화면 (WKWebView 래퍼)
    └── Common/              # 날짜 표시 형식, 오류 문구
GithubSearchTests/           # 단위 테스트 (Swift Testing)
├── App/                     # AppCoordinator
├── Domain/
├── Data/
├── Presentation/
└── TestDoubles/             # Fake·Stub, 가짜 HTTP 응답(URLProtocol), 고정 시계
GithubSearchUITests/         # Xcode 템플릿 그대로 (UI 테스트는 작성하지 않음)
```

두 타깃 모두 Xcode 폴더 동기화를 써서, 파일을 추가할 때 프로젝트 파일을 고칠 필요가 없습니다.

### 계층 간 의존 방향
```
App ──▶ Presentation ──▶ Domain ◀── Data
 └──────────────────────────────────▶ Data
```
- **Domain:** Foundation만 import합니다. Presentation·Data 타입을 모릅니다.
- **Presentation:** Domain만 참조합니다. 화면은 Domain 엔티티(`GitHubRepo` 등)만 다루고, DTO는 Data 밖으로 나가지 않습니다.
- **Data:** Domain 프로토콜을 구현합니다. SwiftUI를 import하지 않습니다.
- **App:** 구체 타입(Default UseCase, Repository, API 클라이언트)을 만드는 유일한 계층입니다. 화면 이동과 ViewModel 소유도 App이 맡습니다.
- **외부 패키지:** `import Alamofire`는 `Data/`에만, `import Kingfisher`는 `Presentation/`에만 있습니다.

모듈이 하나라 컴파일러가 이 규칙을 강제하지 않습니다. 그래서 단계마다 `grep`으로 점검했습니다(계획 문서 3절).

## 설계

### MVVM + Clean Architecture
- 정책(최근 검색어의 정렬·개수·중복 처리, 페이지 상한 등)은 Domain의 UseCase와 정책 타입에 둡니다. 화면과 저장·네트워크 방식에서 분리하기 위해서입니다.
- 의존성은 생성자로 주입합니다. 테스트에서는 프로토콜 자리에 테스트 더블을 넣습니다.
- 두 ViewModel은 App의 팩토리 프로토콜(`SearchViewModelFactory`, `SearchResultViewModelFactory`)로 만듭니다. `AppAssembly`가 UseCase·Repository·API 클라이언트를 앱 수명 동안 한 번 조립하고, 팩토리 구현은 그 의존성으로 ViewModel을 만듭니다. 화면은 구체 타입을 모른 채 만들어진 ViewModel 객체를 받습니다.

### 화면 이동과 ViewModel 소유 (Coordinator)
- 각 화면은 이동 의도만 Presentation의 프로토콜로 정합니다. 검색 화면은 `SearchCoordinator`(결과 모드에서 보여 줄 결과 화면), 결과 화면은 `SearchResultCoordinator`(행을 눌렀을 때 저장소 웹 화면으로 이동)입니다.
- App의 `AppCoordinator` 하나가 두 프로토콜을 구현하고, `GithubSearchApp`이 앱 수명 동안 하나를 소유합니다. 내비게이션 스택과 이동 경로(`AppRoute`)도 App이 구성합니다. 결과 행은 버튼이라 오른쪽 이동 화살표가 없습니다.
- `SearchViewModel`은 앱 수명 동안 하나입니다. 결과 ViewModel은 제출마다 만들어, 그 제출이 결과 모드에 있는 동안만 `AppCoordinator`가 보관합니다. 새 제출이나 결과 모드 이탈(검색어 비움·수정)이 일어나면 그 동작 안에서 보관을 놓아 진행 중인 요청이 취소됩니다.
- 이 규칙은 SwiftUI의 View 수명에 맡기지 않고 `AppCoordinator` 단위 테스트로 확인합니다.

### ViewModel: State / Action
두 화면의 ViewModel(`SearchViewModel`, `SearchResultViewModel`)은 같은 형태입니다.

```swift
final class SearchResultViewModel: ObservableObject {
    @Published private(set) var state: State
    func send(_ action: Action)
}
```
- View는 `send(_:)`로 동작을 보내고 `state`만 읽습니다. 상태는 ViewModel 안에서만 바뀝니다.
- `ObservableObject` + `@Published`를 씁니다. ViewModel은 `AppCoordinator`가 소유하고, View는 `@ObservedObject`로 관찰만 합니다.
- `send`가 일으키는 상태 변화는 바로 반영됩니다. 결과 ViewModel의 비동기 요청은 ViewModel이 가진 작업(`Task`) 하나로 관리합니다.

### 동시성
| 계층 | 격리 | 이유 |
|---|---|---|
| Domain | `nonisolated` | 실행 맥락(UI 액터)에 의존하지 않습니다 |
| Data | `nonisolated` | 응답을 MainActor 밖에서 디코딩할 수 있어야 합니다 |
| Presentation | MainActor (기본 격리) | 화면 상태는 UI 액터에서 다룹니다 |
| App | MainActor (기본 격리) | |

- Domain 엔티티와 DTO는 `Sendable` 값 타입입니다.
- JSON 디코딩은 Alamofire 직렬화 큐(메인 밖)에서 일어납니다.
- 결과 ViewModel이 버려지면(새 검색어 제출, 결과 화면 이탈) 진행 중인 요청을 취소합니다. 이전 검색의 응답은 화면에 반영하지 않습니다. 웹 화면으로 이동하는 것은 이탈로 보지 않아 요청이 이어집니다.
- 경고를 숨기는 우회(`@preconcurrency import`, `nonisolated(unsafe)`, `@unchecked Sendable`, `DispatchQueue.main.async`, `Task.detached`)는 쓰지 않습니다. 빌드 경고 0개를 유지합니다.

### 화면 모드 전환
검색 화면은 하나이고, 상태(`SearchMode`)에 따라 아래 세 가지 중 하나를 보여 줍니다.

```swift
enum SearchMode: Equatable {
    case recent                       // 최근 검색
    case autocomplete                 // 자동완성
    case result(SearchSubmission)     // 검색 결과
}
```

| 상황                    | 모드                                                 |
| --------------------- | -------------------------------------------------- |
| 검색어가 비었거나 공백 뿐        | `recent`                                           |
| 검색어 입력 중              | `autocomplete`: 검색어를 포함하는 최근 검색어, 대소문자 무시, 날짜 내림차순 |
| 검색 제출, 최근 검색어·자동완성 선택 | `result`: 검색어를 최근 검색어 맨 앞에 저장                      |
| 결과 모드에서 검색어를 고침       | `recent` 또는 `autocomplete`. 다시 제출해야 결과로 돌아갑니다      |
| `취소`                  | `recent`                                           |

- **최근 검색어:** UserDefaults에 최대 10개 저장합니다. 대소문자만 다른 같은 검색어는 하나로 합치고, 마지막에 입력한 표기와 시각으로 맨 앞에 둡니다. 검색을 실행하는 순간에 저장하므로, 검색이 실패해도 기록은 남습니다.
- **같은 검색어 다시 제출:** 제출(`SearchSubmission`)마다 다른 `id`를 줍니다. `AppCoordinator`가 제출마다 결과 ViewModel을 새로 만들고 결과 화면도 이 `id`로 다시 만들어지므로, 같은 검색어도 1페이지부터 새로 검색합니다.
- **결과 화면의 위치:** 결과 화면은 검색 화면의 결과 모드 영역이고, 내비게이션 스택은 App이 구성합니다. 결과 ViewModel은 `AppCoordinator`가 보관하므로 웹 화면에서 돌아와도 목록, 스크롤 위치, 진행 중이던 요청이 그대로입니다.
- **취소 처리:** `취소`는 시스템이 검색어를 비울 때 들어오는 입력 변경으로 처리합니다. 검색창이 닫히는 일은 화면 전환(push) 중에도 일어나기 때문에 취소로 보지 않습니다.

### 페이지 불러오기 정책
| 항목 | 정책 |
|---|---|
| 페이지 크기 | API 기본값 30개. 요청에는 `q`, `page`만 넣습니다 |
| 미리 불러오기 | 불러온 목록의 끝에서 10번째 이내 항목이 화면에 나타나면 다음 페이지를 요청합니다. 이미 요청 중이거나 실패 상태이면 요청하지 않습니다 |
| 페이지 상한 | 성공한 페이지 수 × 30이 `min(total_count, 1000)` 이상이면 멈춥니다. GitHub 검색 API는 검색당 1,000개까지만 제공하고, 그 이상은 오류(422)가 됩니다 |
| 중복 제거 | 검색 중 결과 순서가 바뀌어 같은 저장소가 다음 페이지에 다시 오면, 이미 있는 `id`는 붙이지 않습니다 |
| 모두 중복인 페이지 | 새로 붙은 항목이 없으면 화면 표시를 기다리지 않고 바로 다음 페이지를 요청합니다 |
| 빈 페이지 | 받은 항목이 없으면(걸러진 뒤 기준) 더 요청하지 않습니다 |
| 총 개수 표시 | 지역 설정과 무관하게 천 단위 쉼표를 붙입니다(예: `266,714개 저장소`) |

### 오류 처리와 API 응답 디코딩
**오류 분류:** 네트워크 계층이 오류를 Domain의 `SearchError`로 바꾸고, 화면은 그에 맞는 문구와 `다시 시도` 버튼을 보여 줍니다.

| 상황 | `SearchError` | 화면 문구 |
|---|---|---|
| 연결 실패, 타임아웃, 오프라인 | `.network` | 네트워크 연결을 확인해 주세요. |
| HTTP 403, 429 | `.rateLimited` | 요청 한도를 초과했습니다. 잠시 후 다시 시도해 주세요. |
| 그 밖의 2xx가 아닌 응답 | `.server(statusCode:)` | 검색 결과를 불러오지 못했습니다. |
| 2xx지만 응답을 해석할 수 없음 | `.decoding` | 검색 결과를 불러오지 못했습니다. |
| 요청 취소 | 오류로 바꾸지 않고 취소를 그대로 전달 | 없음 |

**오류 표시 위치**
- 첫 페이지 실패는 결과 영역 전체에 보여 줍니다.
- 다음 페이지 실패는 목록 하단에 보여 주고, 이미 불러온 목록은 유지합니다. 실패한 뒤에는 자동으로 다시 요청하지 않고, `다시 시도`를 눌러야 같은 페이지를 다시 요청합니다.

**디코딩 방침:** 항목 하나가 잘못됐다고 응답 전체가 실패하지 않게 합니다([.claude/rules/dto-decoding.md](.claude/rules/dto-decoding.md)).
- DTO는 실패할 수 있는 타입(`URL` 등)으로 직접 받지 않고, 원본 `String`/`Int`로 받습니다. Domain 타입으로 바꾸는 일은 Data 계층이 합니다.
- `owner.avatar_url`이 비었거나 URL이 아니면 `avatarURL = nil`이고, 화면은 대체 이미지를 보여 줍니다.
- `html_url`이 URL이 아니면 웹 화면을 열 수 없으므로 그 항목을 결과에서 뺍니다.
- "URL이다"는 `http`·`https` scheme과 host가 있는 절대 URL을 뜻합니다. iOS 17부터 `URL(string:)`이 잘못된 문자를 인코딩해 거의 항상 값을 돌려주기 때문에, scheme과 host까지 확인합니다.
- 2xx가 아닌 응답은 본문이 결과 형태로 디코딩되더라도 오류로 처리합니다.

### 저장소 웹 화면
- `WKWebView`를 `UIViewRepresentable`로 감싸 push로 엽니다. 결과 행을 누르면 `AppCoordinator`가 이동 경로에 추가합니다. 화면 제목은 저장소 이름입니다. 페이지를 불러오는 동안 가운데에 로딩 표시가 나오고, 완료되거나 실패하면 사라집니다.
- iOS 26의 SwiftUI `WebView`는 최소 배포 버전(iOS 17.0) 때문에 쓰지 않았습니다.

### 테스트 구성
- **프레임워크:** 단위 테스트는 Swift Testing(`import Testing`)으로 작성했습니다. 실제 네트워크와 실제 저장소(기본 UserDefaults)를 쓰지 않고, 시간은 주입합니다.

| 계층 | 테스트 대상 | 테스트 더블 |
|---|---|---|
| Domain | 최근 검색어 정책(정렬, 10개 제한, 중복 처리, 자동완성 후보), 검색 UseCase 전달 | `FakeRecentSearchRepository`, `StubSearchRepository`, 고정 시계 `TestClock` |
| Data | UserDefaults 저장·복원, API 요청 URL(검색어 인코딩), 응답 매핑, 항목 제외, 상태 코드·오류 매핑 | 테스트마다 별도의 UserDefaults suite, `StubURLProtocol`(가짜 HTTP 응답) |
| Presentation | 두 ViewModel의 상태 전환, 페이지 정책, 다시 시도, 취소, 날짜·오류 문구 | `FakeRecentSearchUseCase`, `FakeSearchRepositoriesUseCase` |
| App | `AppCoordinator`의 검색 ViewModel 생성, 결과 ViewModel 보관·해제, 웹 화면 이동 경로 | `FakeSearchViewModelFactory`, `FakeSearchResultViewModelFactory` |

- **Data 테스트:** `URLSessionConfiguration.protocolClasses`에 `StubURLProtocol`을 넣어 HTTP 응답을 가짜로 바꿉니다. 이렇게 Repository와 API 클라이언트를 실제 네트워크 없이 함께 검증합니다. 테스트 타깃은 Alamofire를 import하지 않습니다.
- **결과 ViewModel 테스트:** Fake UseCase는 미리 정한 응답을 즉시 돌려줍니다. 테스트는 ViewModel이 노출한 요청 작업(`task`)이 끝날 때까지 기다린 뒤 상태를 검사합니다. `Task.sleep`으로 타이밍을 맞추지 않으므로 결과가 실행할 때마다 같습니다.
- **사람 확인:** 화면 배치, 스크롤, 웹 화면처럼 단위 테스트로 확인하기 어려운 항목은 두 시뮬레이터에서 사람이 확인했습니다(계획 문서 8절).

## AI 활용
이 프로젝트는 Claude Code를 활용해 진행했습니다. 계획, 인수조건, 테스트, 검토에는 AI를 활용했고, 결정과 핵심 구현은 직접 했습니다.

| 내용 | 위치 |
|---|---|
| AI 프롬프트와 활용 기록 (목적 → 프롬프트 → 결과 요약 → 내 판단 → 검증) | [docs/prompts/](docs/prompts/) |
| 설계 문서: 구현 계획, Given-When-Then 인수조건 | [docs/plans/](docs/plans/) |
| 작업 흐름과 기록 목록 | [docs/README.md](docs/README.md) |
| Claude 스킬·서브에이전트·규칙 | [.claude/](.claude/) |

**작업 흐름**
1. **계획:** `/make-plan`으로 구현 계획을 만들고, `plan-reviewer`가 요구사항과 대조해 평가합니다.
2. **인수조건:** `gwt-ac`로 인수조건 표를 만듭니다.
3. **단계별 반복**
   - `/step-tests N`: AI가 실패하는 테스트를 작성합니다.
   - 테스트를 통과하는 코드는 직접 구현합니다.
   - `implementation-reviewer`가 독립적으로 평가합니다.
   - 시뮬레이터에서 직접 확인합니다.
4. **마무리:** 커밋하고 PR을 만든 뒤, `/prompt-log`로 기록을 남깁니다.
