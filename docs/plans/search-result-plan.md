# 검색 결과 화면 구현 계획 (요구사항 2)

> 짝 문서: [search-screen-plan.md](search-screen-plan.md) (요구사항 1. 검색 화면). 이 문서의 1~4단계는 짝 문서와 무관하게 진행할 수 있고, 5단계는 짝 문서 10절 4단계가 끝난 뒤 시작한다.

## 0. 진행 방식
- 10절의 단계를 순서대로 하나씩 진행한다. 한 단계의 확인 기준을 모두 통과해야 다음 단계로 넘어간다.
- 각 단계는 테스트를 먼저 쓰고, 실패(선언만 있는 상태의 컴파일 실패 포함)를 확인한 뒤 구현한다. 단위 테스트 대상이 없는 단계(1단계 패키지 추가, 5단계 View·조립)는 확인 기준의 빌드·전체 테스트·사람 확인으로 대신한다.
- 계획에 없는 화면·기능·계약(프로토콜 요구사항, 모델 필드, 상태 케이스)·외부 의존을 추가하지 않는다. 필요하면 멈추고 계획 수정을 제안한다.
- 모호하면 추측하지 않고 질문한다. 경고·오류를 덮지 않고 원인을 보고한다.
- `project.pbxproj`를 직접 편집하지 않는다. 패키지 추가 등 설정 변경은 "(나)" 작업으로 사람에게 요청한다.
- 커밋·브랜치·PR은 사람이 한다(나). 각 단계의 확인 기준을 통과하면 그 단계를 커밋한다. AI는 커밋 메시지만 제안한다.
- 테스트는 실제 네트워크에 요청하지 않는다.
- AI 활용 기록은 단계마다 `/prompt-log`로 `docs/prompts/`에 남긴다.

## 1. 목표와 범위

요구사항 출처: `docs/requirements/requirements.md` "요구사항 2. 검색 결과 화면"과 "[Endpoint]", 예시 이미지 `docs/requirements/images/example-2.png`

Endpoint (원문): `[GET] https://api.github.com/search/repositories?q={keyword}&page={page}` (예: `https://api.github.com/search/repositories?q=swift&page=1`)

### 필수
| ID | 요구사항 (원문) |
|---|---|
| R1 | 검색 결과를 List 형태로 보여줍니다. |
| R2 | 총 검색 결과 수를 보여줍니다. |
| R3 | 저장소 정보를 보여줍니다. Thumbnail : owner.avatar_url / Title : name / Description : owner.login |
| R4 | 검색 결과 선택 시, WebView 를 통해 해당 저장소로 이동합니다. |

### 추가 구현
| ID | 요구사항 (원문) |
|---|---|
| O1 | Scroll 중간에 Next Page 를 미리 호출합니다. |
| O2 | Next Page 를 로딩할 때, 로딩 상태를 보여줍니다. |

### 짝 문서와의 경계
- 짝 문서가 넘겨주는 것: 결과 모드의 **제출**(`SearchMode.result(SearchSubmission)`, 검색어 `keyword` 포함). 제출이 바뀔 때마다(같은 검색어 재제출 포함) 결과 영역은 새로 시작한다(짝 문서 S10).
- 이 문서는 짝 문서의 결과 모드 임시 화면을 실제 결과 화면으로 대체한다. 짝 문서의 상태·규칙은 바꾸지 않는다.

### 범위 밖
- 정렬·필터 등 검색 옵션, GitHub 인증 토큰
- 저장소 상세 정보 화면(선택 시 WebView로만 이동)
- WebView 안의 오류 처리(오류 문구·다시 시도), 앞으로/뒤로 버튼
- 결과 캐시·오프라인 표시
- UI 테스트(XCUITest) 작성
- iPad 전용 레이아웃 (지원 기기 설정은 그대로 두고 같은 화면을 쓴다)

## 2. 기술 결정

| 항목 | 결정 | 이유 |
|---|---|---|
| 아키텍처 | 짝 문서와 같다 (MVVM + Clean) | 사용자 결정. `SearchRepositoriesUseCase`는 Repository 호출을 전달하는 얇은 계층이지만 구조 일관성을 위해 둔다 |
| 네트워크 | Alamofire 5.12.2 (Swift Package Manager, Exact Version) | 사용자 결정(기본 사용 라이브러리). 버전을 고정해 빌드 결과가 패키지 갱신에 좌우되지 않게 한다 |
| 썸네일 이미지 | Kingfisher 8.17.1 (Swift Package Manager, Exact Version). 아바타는 표시 크기(40×40pt, 화면 배율 반영)로 줄여 디코딩·캐시한다 | 사용자 결정. 스크롤 중 이미지 캐시. 버전 고정 이유는 네트워크와 같다. 원본 크기로 디코딩·캐시하지 않아 긴 목록의 메모리 사용을 줄인다(이슈 #33) |
| WebView | WebKit의 웹 뷰(`WKWebView`)를 SwiftUI로 감싸 화면 전환(push)으로 연다. 결과 화면은 선택한 저장소를 `SearchResultCoordinator`에 알린다. 이동 경로는 App의 `AppCoordinator`가 추가하고, 스택은 App이 구성한다(이동·의존성 전달 계획 2절). 화면 제목은 저장소 `name`. 페이지를 불러오는 동안 가운데에 로딩 표시를 두고, 완료·실패 시 감춘다 | 요구사항이 WebView를 지정한다. iOS 26의 SwiftUI `WebView`는 최소 버전(iOS 17.0) 때문에 쓰지 않는다. 로딩 표시는 사용자 결정 |
| 페이지 크기 | API 기본값(한 페이지 30개)을 쓴다. 요청에 `q`, `page` 외 파라미터를 넣지 않는다 | 요구사항 Endpoint 원문을 그대로 따른다 |
| 다음 페이지 요청 시점 | 불러온 목록의 끝에서 10번째 이내 항목이 화면에 나타날 때 | 사용자 결정. "Scroll 중간에 미리 호출"의 기준 |
| 페이지 상한 | **요청에 성공한 페이지 수 × 30**이 `min(total_count, 1000)` 이상이면 더 요청하지 않는다. 걸러지거나 중복으로 빠진 항목 수와는 무관하다. 단, 걸러낸 뒤 항목이 하나도 없는 페이지는 종료로 본다(P8, 드문 경우를 위한 의도된 단순화) | GitHub 검색 API는 검색당 최대 1,000개 결과만 제공하고, 그 범위를 넘는 페이지 요청은 오류(422)가 된다 |
| 천 단위 구분 | 기기 지역 설정과 무관하게 쉼표로 구분한다 | 예시 이미지와 같고, 테스트 결과가 기기 설정에 좌우되지 않는다 |
| 상태 관리 | `SearchResultViewModel`은 `State` + `Action`(`send`) 단방향, `ObservableObject` + `@Published`. 짝 문서 `SearchViewModel`과 같은 형태 | 사용자 결정. 두 화면의 ViewModel 형태를 맞춘다 |
| 오류 표시 | 안내 문구 + `다시 시도` 버튼. 첫 페이지 실패는 결과 영역, 다음 페이지 실패는 목록 하단. 이미 불러온 목록은 유지 | 사용자 결정 |
| 테스트 | Swift Testing. Data 계층은 HTTP 응답을 가짜로 대체해 검증한다 | 실제 네트워크·요청 한도에 테스트가 좌우되지 않게 |

### 이름 규칙
- 프로젝트 `GithubSearch`, 앱 타깃 `GithubSearch`, 단위 테스트 타깃 `GithubSearchTests`, 스킴 `GithubSearch`.
- GitHub 저장소 엔티티는 Clean의 `Repository` 계층 이름과 헷갈리지 않도록 `GitHubRepo`로 부른다.
- API 응답 형태 타입은 `DTO` 접미사를 붙이고 Data 계층에만 둔다.

## 3. 디렉터리 구조와 의존 규칙

짝 문서 3절 구조에 아래를 더한다.
```
GithubSearch/
├── Domain/
│   ├── Entities/        # GitHubRepo, GitHubRepoPage, SearchError, SearchPolicy
│   ├── Interfaces/      # SearchRepository
│   └── UseCases/        # SearchRepositoriesUseCase
├── Data/
│   ├── Network/         # GitHubAPI(엔드포인트 정의), GitHubAPIClient(Alamofire 요청 실행·오류 매핑)
│   ├── DTOs/            # SearchRepositoriesResponseDTO.swift: SearchRepositoriesResponseDTO, GitHubRepoDTO, GitHubOwnerDTO
│   └── Repositories/    # SearchRepository 구현
└── Presentation/
    ├── SearchResult/    # 결과 목록 View, SearchResultViewModel, SearchResultCoordinator(프로토콜)
    └── RepoWeb/         # WebView 화면
GithubSearchTests/
├── Domain/
├── Data/
├── Presentation/
└── TestDoubles/
```
- 결과 ViewModel 팩토리(`SearchResultViewModelFactory` 프로토콜과 구현), `AppCoordinator`, 이동 경로 `AppRoute`는 App에 있다(이동·의존성 전달 계획 3절).

### 의존 방향
짝 문서와 같다: `App → Presentation → Domain ← Data`, App은 Data의 구체 타입을 생성한다.
- `import Alamofire`는 `Data/`에만 있다.
- `import Kingfisher`는 `Presentation/`에만 있다.
- DTO는 Data 밖으로 나가지 않는다. Presentation은 `GitHubRepo`만 안다.
- Domain은 Foundation 외에 import하지 않는다.

### 점검 방법 (단계마다)
단계별 "3절 점검"은 아래 항목과 짝 문서 3절 점검을 모두 포함한다.
- `grep -rln "import Alamofire" GithubSearch | grep -v "/Data/"` 결과가 없다.
- `grep -rln "import Alamofire\|import Kingfisher" GithubSearchTests` 결과가 없다.
- `grep -rln "import Kingfisher" GithubSearch | grep -v "/Presentation/"` 결과가 없다.
- `grep -rn "DTO" GithubSearch/Presentation GithubSearch/Domain` 결과가 없다.
- `grep -rn "^import" GithubSearch/Domain | grep -v "Foundation"` 결과가 없다.
- `grep -rn "GitHubSearchRepository(\|DefaultSearchRepositoriesUseCase(" GithubSearch/Presentation` 결과가 없다.

## 4. 계층별 내용

### Domain
```swift
struct GitHubRepo: Equatable, Identifiable, Sendable {
    let id: Int
    let name: String          // Title
    let ownerLogin: String    // Description (owner.login)
    let avatarURL: URL?       // Thumbnail (owner.avatar_url)
    let htmlURL: URL          // WebView로 여는 저장소 주소 (html_url)
}

struct GitHubRepoPage: Equatable, Sendable {
    let totalCount: Int       // total_count
    let items: [GitHubRepo]
}

enum SearchError: Error, Equatable, Sendable {
    case network              // 연결 실패, 타임아웃
    case rateLimited          // 요청 한도 초과
    case server(statusCode: Int)
    case decoding
}

enum SearchPolicy {
    static let pageSize: Int      // 30 (2절 페이지 크기, API 기본값)
    static let maxResults: Int    // 1000 (2절 페이지 상한, GitHub 검색당 최대 결과 수)
}

protocol SearchRepository {
    /// 실패는 SearchError로만 던진다. 요청 작업이 취소되면 SearchError로 바꾸지 않고 Swift 표준 취소 오류(CancellationError)로 끝낸다
    func search(keyword: String, page: Int) async throws -> GitHubRepoPage
}

protocol SearchRepositoriesUseCase {
    /// 실패는 SearchError로만 던진다. 요청 작업이 취소되면 SearchError로 바꾸지 않고 Swift 표준 취소 오류(CancellationError)로 끝낸다
    func execute(keyword: String, page: Int) async throws -> GitHubRepoPage
}
```
- `page`는 1부터 시작한다.
- `DefaultSearchRepositoriesUseCase`는 `SearchRepository`를 생성자로 받아 결과와 오류를 그대로 전달한다.

### Data
- `GitHubSearchRepository`는 `SearchRepository`를 따르며, 생성자로 네트워크 의존을 받아, 테스트가 실제 네트워크 없이 HTTP 응답을 대체할 수 있게 한다. 테스트 타깃은 Alamofire·Kingfisher를 import하지 않으므로, 이 생성자는 테스트가 Foundation 타입만으로 가짜 응답을 넣을 수 있는 형태여야 한다.
- API 호출은 Repository와 분리해 `Data/Network/`에 둔다.
  - `GitHubAPI`: 엔드포인트 정의(경로·메서드·쿼리). API가 늘면 여기에 추가한다.
  - `GitHubAPIClient`: `init(configuration: URLSessionConfiguration)`로 Alamofire `Session`을 만들고, `GitHubAPI` 요청을 실행·디코딩한다. 네트워크 오류의 `SearchError` 매핑과 취소 전파를 맡는다.
  - `GitHubSearchRepository`: `init(client: GitHubAPIClient)`로 클라이언트를 받아 요청하고, DTO를 `GitHubRepoPage`로 매핑한다(항목 제외·`nil` 처리).
  - 테스트는 `URLSessionConfiguration`의 `protocolClasses`로 HTTP 응답을 대체해 Repository와 클라이언트를 함께 검증한다.
- 요청: `GET https://api.github.com/search/repositories`, 쿼리 `q={keyword}`, `page={page}`. 검색어는 URL 인코딩된다(공백·`+`·한글 포함).
- 응답 매핑: `total_count → totalCount`, `items[].id → id`, `name → name`, `owner.login → ownerLogin`, `owner.avatar_url → avatarURL`, `html_url → htmlURL`.
- "URL이다"는 `http`·`https` scheme과 host가 있는 절대 URL을 뜻한다. iOS 17 이상의 `URL(string:)`은 잘못된 문자를 인코딩해 `nil`을 거의 돌려주지 않으므로, 변환 결과의 scheme·host까지 확인한다.
- `avatar_url`이 비었거나 URL이 아니면 `avatarURL`은 `nil`이다(썸네일 자리 표시).
- `html_url`이 URL이 아닌 항목은 결과에서 뺀다. 화면 계층의 "항목이 비었다"는 판단은 이렇게 걸러낸 뒤의 `items` 기준이다.

### 오류 매핑
| 상황 | `SearchError` | 화면 문구 |
|---|---|---|
| 연결 실패, 타임아웃, 오프라인 (요청 작업이 취소되지 않았는데 온 `URLError.cancelled` 포함) | `.network` | `네트워크 연결을 확인해 주세요.` |
| HTTP 403, 429 (403은 원인과 무관하게 모두 요청 한도로 취급하는 의도된 단순화) | `.rateLimited` | `요청 한도를 초과했습니다. 잠시 후 다시 시도해 주세요.` |
| 그 밖의 2xx가 아닌 상태 (본문이 결과 형태로 디코딩되더라도 오류) | `.server(statusCode:)` | `검색 결과를 불러오지 못했습니다.` |
| 2xx지만 응답을 해석할 수 없음 | `.decoding` | `검색 결과를 불러오지 못했습니다.` |
| 요청이 취소됨(ViewModel이 버려짐) | `SearchError`로 바꾸지 않고 취소를 그대로 전파한다. ViewModel은 상태를 바꾸지 않는다 | 없음 |

## 5. 화면 구성과 전환

배치와 모양은 예시 이미지 `docs/requirements/images/example-2.png`를 따른다. 결과 화면은 짝 문서 `Search` 화면의 결과 모드 영역이다.

| 영역 | 내용 |
|---|---|
| 총 개수 | 목록 위에 `{total_count}개 저장소`, 지역 설정과 무관한 천 단위 쉼표 (예: `266,714개 저장소`) |
| 목록 행 | 왼쪽 썸네일(`avatarURL`, 없거나 실패하면 자리 표시), 제목 `name`, 그 아래 설명 `ownerLogin`. 행 오른쪽 이동 화살표는 없고, 행 전체를 누를 수 있다 |
| 목록 하단 | 다음 페이지 로딩 중이면 로딩 표시. 다음 페이지 실패면 문구 + `다시 시도` |
| 첫 페이지 로딩 | 결과 영역에 로딩 표시 |
| 첫 페이지 실패 | 결과 영역에 문구 + `다시 시도` |
| 결과 없음 | 결과 영역에 `검색 결과가 없습니다.` |
| 저장소 웹 화면 | 저장소 `htmlURL` 페이지를 WebView로 표시, 제목은 `name`, 뒤로 가기로 결과 목록에 돌아간다 |

| 어디서 | 무엇을 하면 | 결과 |
|---|---|---|
| 결과 목록 | 행 선택 | `SearchResultCoordinator`에 저장소를 알리고, App이 저장소 웹 화면으로 push한다. `htmlURL`과 `name`을 넘긴다 |
| 결과 목록 (키보드가 올라와 있음) | 목록 스크롤 | 키보드가 내려간다. 검색어·결과 모드·진행 중인 요청·불러온 목록은 그대로다. 최근 검색·자동완성 목록에는 적용하지 않는다 |
| 저장소 웹 화면 | 뒤로 가기 | 결과 목록(스크롤 위치·불러온 목록 유지) |
| 결과 영역 | 첫 페이지 `다시 시도` | 1페이지를 다시 요청 |
| 목록 하단 | `다시 시도` | 실패한 다음 페이지를 다시 요청 |

## 6. 상태 처리

```swift
enum SearchResultPhase: Equatable {
    case loading                  // 첫 페이지 요청 중
    case loaded                   // 항목 1개 이상
    case empty                    // total_count 0 또는 항목 없음
    case failed(SearchError)      // 첫 페이지 실패
}

enum NextPageState: Equatable {
    case idle                     // 더 불러올 수 있고 요청 중이 아님
    case loading                  // 다음 페이지 요청 중
    case failed(SearchError)      // 다음 페이지 실패
    case exhausted                // 더 불러올 것이 없음
}

@MainActor
final class SearchResultViewModel: ObservableObject {
    struct State: Equatable {
        var phase: SearchResultPhase = .loading
        var items: [GitHubRepo] = []
        var totalCount: Int = 0
        var nextPageState: NextPageState = .idle
    }

    enum Action {
        case onAppear                         // 결과 영역 표시
        case itemAppeared(GitHubRepo)         // 항목이 화면에 나타남
        case retry                            // 첫 페이지 다시 시도
        case retryNextPage                    // 다음 페이지 다시 시도
    }

    private let keyword: String
    private let useCase: SearchRepositoriesUseCase
    @Published private(set) var state: State
    private(set) var task: Task<Void, Never>? // 진행 중인(또는 마지막으로 시작한) 요청 작업
    var totalCountText: String { get }        // "{n}개 저장소", 지역 설정과 무관한 천 단위 쉼표

    init(keyword: String, useCase: SearchRepositoriesUseCase)
    func send(_ action: Action)
}

// Presentation/Common: 오류 화면 문구 (4절 오류 매핑 표)
enum SearchErrorMessage {
    static func text(for error: SearchError) -> String
}
```
- `SearchResultViewModel`은 검색어와 `SearchRepositoriesUseCase`를 생성자로 받는다. 제출 한 번에 하나가 만들어지고, 결과 영역을 떠나면(새 제출, 결과 모드 이탈) 버려진다.
- `send`는 동기 함수다. 요청을 시작하는 동작은 `send` 안에서 바로 새 요청 작업을 `task`에 담는다. 테스트는 이 작업이 끝날 때까지 기다린 뒤 상태를 검사한다.
- 동작에 따른 상태 변화(다음 페이지 요청·재시도 시 `nextPageState == .loading`, 첫 페이지 재시도 시 `phase == .loading`)와 중복 요청 방지 판단은 `send` 안에서 바로 일어난다. 응답 전에 같은 동작이 연달아 와도 요청은 한 번이다.
- 결과 ViewModel은 App이 만들고 소유한다. 짝 문서의 `SearchViewModel` 생성자·상태는 바꾸지 않고, Presentation은 구체 UseCase·Repository를 생성하지 않는다.
  - 수단은 App의 `SearchResultViewModelFactory` 프로토콜(`makeSearchResultViewModel(keyword:)`)이다. `AppCoordinator`가 제출별로 이 팩토리로 만들어, 그 제출이 결과 모드에 있는 동안만 보관하고 결과 화면에 객체로 넘긴다(이동·의존성 전달 계획 6절 C1~C4).
  - 구현(`DefaultSearchResultViewModelFactory`)은 `AppAssembly`가 앱 수명 동안 한 번 만든 UseCase 하나를 들고 있어, 네트워크 세션(`GitHubAPIClient`)은 앱 전체에서 공유하고 결과 ViewModel은 제출마다 새로 만든다(P11).

### 사용자 동작
| 동작 | Action | 설명 |
|---|---|---|
| 결과 영역 표시 | `.onAppear` | 처음 표시될 때만 1페이지 요청 시작 |
| 항목 표시 | `.itemAppeared(GitHubRepo)` | 특정 항목이 화면에 나타남 (다음 페이지 판단) |
| 첫 페이지 다시 시도 | `.retry` | 첫 페이지 실패 화면의 `다시 시도`. 1페이지를 다시 요청 |
| 다음 페이지 다시 시도 | `.retryNextPage` | 목록 하단의 `다시 시도`. 실패한 페이지를 다시 요청 |

### 동작 규칙
- P0. 생성 직후 `phase == .loading`, `nextPageState == .idle`, `items`는 비어 있고 `totalCount == 0`이다. `phase == .loaded`가 되기 전에는 다음 페이지를 요청하지 않는다.
- P1. 결과 영역이 처음 표시되면 `.loading`인 채로 `keyword`로 1페이지를 요청한다. 1페이지 요청은 ViewModel 하나당 한 번만 자동으로 시작하며, 결과 영역이 다시 표시되어도(웹 화면에서 돌아옴 등) 요청하지 않고 상태를 유지한다.
- P2. 1페이지가 항목과 함께 도착하면 `phase == .loaded`, `items`는 받은 항목, `totalCount`는 `total_count`다.
- P3. 1페이지의 `total_count`가 0이거나 (걸러낸 뒤) 항목이 없으면 `phase == .empty`이고 `nextPageState == .exhausted`다.
- P4. 1페이지가 실패하면 `phase == .failed(오류)`이고 `items`는 비어 있다. 다시 시도하면 P1부터 다시 진행한다. 첫 페이지 다시 시도는 `phase == .failed`일 때만 동작하고 그 밖에는 무시한다.
- P5. 끝에서 10번째 이내 항목(목록 길이 n일 때 인덱스 n-10 이상)이 나타나고 `nextPageState == .idle`이면 다음 페이지를 요청하고 `nextPageState == .loading`이 된다.
- P6. 다음 페이지 요청 중에는 추가 요청을 하지 않는다. 성공한 페이지를 다시 요청하지 않는다(실패한 페이지의 재시도는 P9).
- P7. 다음 페이지가 도착하면 항목이 `items` 뒤에 붙고, `totalCount`는 가장 최근 응답 값으로 갱신된다. 이미 `items`에 있는 `id`의 항목은 붙이지 않는다.
- P8. 요청에 성공한 페이지 수 × `SearchPolicy.pageSize`가 `min(totalCount, SearchPolicy.maxResults)` 이상이 되거나 받은 페이지에 (걸러낸 뒤) 항목이 없으면 `nextPageState == .exhausted`이고, 더 요청하지 않는다. 아니면 `.idle`로 돌아간다. 이 판단은 1페이지를 포함해 페이지 요청이 성공할 때마다 적용한다.
- P8a. 받은 페이지에 항목은 있으나 모두 중복이라 새로 붙은 항목이 없고 P8의 종료 조건에 해당하지 않으면, 항목 표시를 기다리지 않고 바로 다음 페이지를 요청한다. 이 자동 요청 중에는 `nextPageState == .loading`이고, 결과에는 P7~P9를 그대로 적용한다.
- P9. 다음 페이지가 실패하면 `nextPageState == .failed(오류)`이고 `items`는 그대로다. 이 상태에서는 항목이 나타나도 자동으로 다시 요청하지 않는다. 다시 시도하면 같은 페이지를 요청하고 `.loading`이 된다. 다음 페이지 다시 시도는 `nextPageState == .failed`일 때만 동작하고 그 밖에는 무시한다.
- P10. 웹 화면으로 이동하는 것은 결과 영역 이탈이 아니다. 진행 중인 요청은 취소되지 않고, 돌아오면 목록·스크롤 위치·상태가 그대로이며 그사이 도착한 응답도 반영돼 있다. 검색창이 활성인 채로 push해 시스템이 검색 상태를 끝내도 결과 모드를 유지한다(검색 상태 종료를 취소로 보지 않는다. 짝 문서 6절 `취소` 행).
- P11. 결과 영역 이탈은 ViewModel이 버려지는 경우(새 제출, 결과 모드 이탈)뿐이다. 버려진 ViewModel의 진행 중인 요청은 취소되고, 이전 검색의 응답은 화면을 바꾸지 않는다. 취소는 오류로 표시하지 않는다.
- P12. 행을 선택하면 그 저장소의 `htmlURL`이 WebView에 열린다.
- P13. 총 개수는 `totalCount`를 지역 설정과 무관한 천 단위 쉼표와 함께 `{n}개 저장소`로 표시한다. `phase == .loaded`일 때만 보인다.
- P14. 오류 문구는 4절 오류 매핑 표를 따른다.

## 7. 동시성 규칙
실제 빌드 설정(앱 타깃): `SWIFT_VERSION = 6.0`, `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, `SWIFT_APPROACHABLE_CONCURRENCY = YES`, Xcode 26.0.1(Swift 6.2). 최소 배포 버전 `IPHONEOS_DEPLOYMENT_TARGET = 17.0`(모든 타깃)이며, iOS 17.0보다 높은 OS에서만 쓸 수 있는 API는 쓰지 않는다.

### 계층별 격리
짝 문서 7절과 같은 기준을 따른다.

| 계층 | 격리 | 이유 |
|---|---|---|
| Domain (`GitHubRepo`, `GitHubRepoPage`, `SearchError`, `SearchPolicy`, `SearchRepository`, `SearchRepositoriesUseCase`, `DefaultSearchRepositoriesUseCase`) | `nonisolated` | Domain은 실행 맥락(UI 액터)에 의존하지 않는다 |
| Data (DTO, `GitHubAPI`, `GitHubAPIClient`, `GitHubSearchRepository`) | `nonisolated` | `nonisolated` 프로토콜인 `SearchRepository`를 따르고, 응답을 MainActor 밖에서 디코딩할 수 있어야 한다 |
| Presentation (`SearchResultViewModel`, View, `SearchErrorMessage`) | MainActor (기본 격리) | 화면 상태는 UI 액터에서 다룬다 |
| App | MainActor (기본 격리) | |

- 앱 타깃은 기본 격리가 MainActor이므로, Domain·Data의 타입 선언에는 `nonisolated`를 명시한다.
- Domain 엔티티와 DTO는 값 타입이며 `Sendable`이고, MainActor 밖에서 생성(디코딩)·전달될 수 있어야 한다.
- 네트워크 대기는 `async`로 하며 메인 스레드를 막지 않는다.
- ViewModel이 버려지면(새 제출, 결과 모드 이탈) 진행 중인 요청 작업은 취소된다(P11). 웹 화면 이동은 해당하지 않는다(P10). 취소는 오류로 표시하지 않는다.
- 금지: `@preconcurrency import`, `nonisolated(unsafe)`, `@unchecked Sendable`, `DispatchQueue.main.async`, `Task.detached`로 경고를 피하는 것. 경고가 나면 원인을 보고한다.
- 구현 단계에서 확인: Alamofire·Kingfisher가 이 설정(Swift 6 언어 모드, MainActor 기본 격리)에서 경고 없이 빌드되는지, `nonisolated` async 함수가 이 설정에서 어디서 실행되는지와 그에 따른 디코딩 위치.
  - 확인 결과(3단계): 두 패키지 모두 경고 없이 빌드된다. `SWIFT_APPROACHABLE_CONCURRENCY = YES`로 `NonisolatedNonsendingByDefault`가 켜져 있어, `nonisolated` async 함수(`GitHubSearchRepository.search`, `GitHubAPIClient.request`)는 호출한 쪽의 실행 맥락에서 돈다(4단계 ViewModel에서 부르면 MainActor). JSON 디코딩은 Alamofire 직렬화 큐에서 일어나 메인 밖이고, DTO → Domain 변환(최대 30개)은 호출한 쪽에서 돈다. 비용이 작아 그대로 둔다.

### 테스트 타깃
- 테스트 타깃(`GithubSearchTests`)에는 `SWIFT_DEFAULT_ACTOR_ISOLATION` 설정이 없어 기본 격리가 nonisolated다. 설정은 바꾸지 않는다.
- Domain·Data 테스트와 Domain 프로토콜을 따르는 테스트 더블은 별도 격리 표기 없이 둔다.
- MainActor 타입(`SearchResultViewModel`, `SearchErrorMessage`)을 다루는 테스트 스위트는 MainActor에 격리한다.

## 8. 테스트

### Domain — `DefaultSearchRepositoriesUseCase` (테스트 더블: `SearchRepository`를 Stub으로 대체)
- 받은 검색어·페이지를 그대로 Repository에 넘기고 결과를 그대로 돌려준다
- Repository의 `SearchError`를 그대로 던진다
- Repository의 취소(`CancellationError`)를 `SearchError`로 바꾸지 않고 그대로 전파한다

### Data — `GitHubSearchRepository` + `GitHubAPIClient` (테스트 더블: `URLProtocol`로 HTTP 응답을 가짜로 대체, 실제 네트워크 호출 없음)
- 요청이 `GET https://api.github.com/search/repositories`이고 쿼리가 `q`, `page`뿐이다
- 공백·`+`·한글이 들어간 검색어가 `q`로 인코딩되어 전달되고, 가짜 응답 계층이 받은 요청 URL의 `q` 값을 디코딩하면 원래 검색어와 같다
- 응답 필드가 `GitHubRepo`·`GitHubRepoPage`로 4절 매핑대로 바뀐다
- `avatar_url`이 없거나 잘못되면 `avatarURL == nil` (빈 문자열, `null`, URL 형태가 아님, 상대 주소)
- `html_url`이 잘못된 항목은 빠진다 (빈 문자열, `null`, URL 형태가 아님, 상대 주소, http·https가 아닌 scheme)
- 오류 매핑: 연결 실패 → `.network`, 403·429 → `.rateLimited`, 500 → `.server(statusCode: 500)`, 해석 불가 본문(JSON 아님, 빈 본문, 필수 키 없음) → `.decoding`
- 2xx가 아닌 응답은 본문이 결과 형태로 디코딩되더라도 상태 코드 오류가 된다
- 요청 작업이 취소되지 않았는데 온 `URLError.cancelled`는 `.network`다
- 요청 작업이 취소되면 `SearchError`가 아닌 `CancellationError`로 끝난다

### Presentation — `SearchResultViewModel` (테스트 더블: `SearchRepositoriesUseCase`를 미리 정한 응답·오류를 요청 순서대로 즉시 돌려주는 Fake로 대체. 테스트는 ViewModel의 요청 작업(`task`)이 끝날 때까지 기다린 뒤 상태를 검사하며, 작업이 없으면 바로 검사해 시간 제한을 기다리지 않고 실패한다. 요청 시점의 상태는 Fake가 요청을 받은 순간 기록한다)
- 표시 시 `.loading`이고 1페이지를 요청한다 (P1)
- 표시가 두 번 일어나도 1페이지 요청은 한 번이고 상태가 유지된다 (P1)
- 1페이지 성공 시 `.loaded`, `items`, `totalCount` (P2)
- 결과 0개 시 `.empty`, `.exhausted` (P3)
- `totalCount`가 30 이하이면 1페이지 성공 뒤 `.exhausted`이고, 항목이 나타나도 다음 페이지를 요청하지 않는다 (P8)
- `total_count`가 0보다 커도 1페이지 `items`가 비어 있으면 `.empty`, `.exhausted` (P3)
- 생성 직후 `.loading`, `.idle`, `items` 비어 있음, `totalCount == 0`이고, `.loaded` 전에는 항목 표시가 있어도 다음 페이지를 요청하지 않는다 (P0)
- 1페이지 실패 시 `.failed`이고 `items`가 비어 있다, 다시 시도 후 성공하면 `.loaded` (P4)
- 실패 상태가 아닐 때 첫 페이지·다음 페이지 다시 시도는 요청을 만들지 않는다 (P4, P9)
- 목록 길이 n일 때 인덱스 n-10 항목이 나타나면 다음 페이지를 요청하고, 인덱스 n-11 항목이 나타나면 요청하지 않는다 (P5)
- 요청 중 항목이 더 나타나도 요청은 한 번이다 (P6)
- 다음 페이지 성공 시 뒤에 붙고 중복 `id`는 빠진다, `totalCount` 갱신 (P7)
- 성공한 페이지 수 × 30이 `totalCount`에 닿거나, 1000에 닿거나, 빈 페이지가 오면 `.exhausted`이고 더 요청하지 않는다 (P8)
- `totalCount`가 1000을 넘고 일부 항목이 걸러지거나 중복으로 빠져도 34페이지 성공 후 `.exhausted`이고 35페이지를 요청하지 않는다 (P8)
- 받은 페이지가 모두 중복이면 항목 표시 없이 바로 다음 페이지를 요청하고 그동안 `.loading`이다, 그 요청이 실패하면 `.failed` (P8a)
- 요청이 진행 중일 때 ViewModel의 마지막 참조가 해제되면, 그 요청 작업이 바로 취소된다 (P11). "취소가 오류로 표시되지 않음"은 상태를 관찰할 ViewModel이 남지 않으므로 테스트하지 않고 사람 확인으로 둔다
- 다음 페이지 실패 시 `.failed`, `items` 유지, 자동 재요청 없음, 다시 시도 시 같은 페이지 요청 (P9)
- `totalCountText`: 266714 → 고정 문자열 `266,714개 저장소`와 같다 (P13). 지역 설정과 무관하다는 점은 P13 규칙으로 두고 테스트로는 검증하지 않는다
- `SearchErrorMessage`: 오류 종류별 문구가 4절 표와 같다 (P14)

### 사람이 시뮬레이터에서 확인
아래 항목은 iOS 26.0(iPhone 17 Pro)과 iOS 17.2(iPhone 15 Pro) 두 시뮬레이터에서 확인한다.
- 검색 결과 화면 배치가 예시 이미지(example-2.png)와 같은 구성이다 (총 개수, 썸네일·제목·설명)
- 스크롤을 끝까지 내리기 전에 다음 페이지가 붙고, 하단에 로딩 표시가 보인다 (O1, O2)
- 행 선택 시 WebView로 해당 저장소가 열리고, 뒤로 가면 목록·스크롤 위치가 그대로다 (R4, P1, P10)
- 다음 페이지 로딩 중에 웹 화면을 열었다가 돌아오면, 그사이 도착한 페이지가 목록에 반영돼 있다 (P10)
- 웹 화면에서 페이지를 불러오는 동안 로딩 표시가 보이고, 완료되거나 실패(비행기 모드)하면 사라진다 (2절 WebView)
- 검색창을 눌러 키보드를 올린 채 결과 목록을 스크롤하면 키보드가 내려가고, 검색어와 결과 목록은 그대로다 (5절 전환표)
- 썸네일이 40×40에 흐리지 않게 보이고, 아바타가 없거나 불러오지 못하면 자리 표시가 보인다 (2절 썸네일 이미지, 이슈 #33)
- 결과 표시 중 새 검색어를 제출하면 이전 결과가 섞이지 않는다 (P11)
- 같은 검색어를 다시 제출하면 목록이 1페이지부터 새로 시작한다 (짝 문서 S10)
- 비행기 모드에서 검색하면 네트워크 문구와 `다시 시도`가 보이고, 복구 후 다시 시도하면 결과가 나온다 (P4)
- 결과가 없는 검색어를 제출하면 `검색 결과가 없습니다.`가 보인다 (P3)
- 스크롤 중 네트워크를 끊어 다음 페이지가 실패하면 목록 하단에 문구와 `다시 시도`가 보이고, 복구 후 다시 시도하면 목록이 이어진다 (P9)

## 9. 빌드·테스트 명령
```bash
xcodebuild build -project GithubSearch.xcodeproj -scheme GithubSearch \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.0'

xcodebuild test -project GithubSearch.xcodeproj -scheme GithubSearch \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.0' \
  -only-testing:GithubSearchTests

# 최소 배포 버전(17.0)에 가장 가까운 설치 런타임: iOS 17.2 시뮬레이터
xcodebuild test -project GithubSearch.xcodeproj -scheme GithubSearch \
  -destination 'platform=iOS Simulator,name=iPhone 15 Pro,OS=17.2' \
  -only-testing:GithubSearchTests
```
- 기본 개발·테스트 기기는 iOS 26.0 iPhone 17 Pro다. 화면을 붙이는 마지막 단계에서는 iOS 17.2 iPhone 15 Pro에서도 단위 테스트를 실행하고 사람 확인 항목을 확인한다(최소 배포 버전 17.0 런타임은 설치돼 있지 않아 17.2로 대신한다).

## 10. 구현 순서

| 단계 | 작업 | 확인 기준 | 상태 |
|---|---|---|---|
| 1 | (나) Xcode에서 Swift Package 추가(테스트 타깃에는 연결하지 않는다): Alamofire(`https://github.com/Alamofire/Alamofire`, Exact Version 5.12.2), Kingfisher(`https://github.com/onevcat/Kingfisher.git`, Exact Version 8.17.1), 둘 다 `GithubSearch` 앱 타깃에만 연결 | `project.pbxproj`에 두 패키지 참조(`kind = exactVersion`, 위 버전)와 앱 타깃 연결이 있다, 빌드 성공, 새 경고 없음(7절 "구현 단계에서 확인") | 완료 |
| 2 | Domain: `GitHubRepo`, `GitHubRepoPage`, `SearchError`, `SearchPolicy`, `SearchRepository`, `SearchRepositoriesUseCase` 선언 → 8절 Domain 테스트 작성(실패 확인) → `DefaultSearchRepositoriesUseCase` 구현 | Domain 테스트 통과, 빌드 경고 없음, 3절 점검 통과 | 완료 |
| 3 | Data: 8절 Data 테스트 작성(실패 확인) → `GitHubAPI`, `GitHubAPIClient`, DTO, `GitHubSearchRepository` 구현 | Data 테스트 통과, 빌드 경고 없음, 3절 점검 통과 | 완료 |
| 4 | Presentation: `SearchResultPhase`, `NextPageState`, `SearchResultViewModel`, `SearchErrorMessage` 선언 → 8절 Presentation 테스트 작성(실패 확인) → 구현 | ViewModel 테스트 통과, 빌드 경고 없음, 3절 점검 통과 | 완료 |
| 5 | 결과 화면 View(5절 구성, Kingfisher 썸네일), 저장소 웹 화면, 짝 문서 결과 모드 임시 화면 대체, App에서 의존성 조립 | 빌드 성공, 전체 단위 테스트 통과(짝 문서 테스트 포함), 빌드 경고 없음, 3절 점검 통과, iOS 17.2 시뮬레이터에서도 단위 테스트 통과, 8절 "사람이 시뮬레이터에서 확인" 항목을 두 시뮬레이터에서 (나)가 확인 | 완료 |
| 6 | 이슈 #33: 썸네일 다운샘플링 | 빌드 성공, Swift 경고 0개, 전체 단위 테스트 통과, 8절 썸네일 사람 확인 항목을 두 시뮬레이터에서 (나)가 확인 | 완료 |

## 부록

### A. 요구사항 추적표
| ID | 요구사항(원문 요지) | 반영 위치(절·타입·필드) | 테스트 | 단계 |
|---|---|---|---|---|
| R1 | 결과를 List 형태로 표시 | 5절 목록 행, 6절 P2·P7, `SearchResultViewModel.items` | Presentation: P0, P2, P7, P11(새 제출 시 이전 검색 결과가 목록에 섞이지 않음) / 사람 확인 | 4, 5 |
| R2 | 총 검색 결과 수 표시 | 4절 `GitHubRepoPage.totalCount`, 5절 총 개수, 6절 P13, `SearchResultViewModel.totalCount`·`totalCountText` | Data: 매핑 / Presentation: P2·P7·P13 / 사람 확인 | 3, 4, 5 |
| R3 | Thumbnail `owner.avatar_url`, Title `name`, Description `owner.login` | 4절 `GitHubRepo.avatarURL`·`name`·`ownerLogin`, 응답 매핑, 5절 목록 행 | Data: 매핑, `avatarURL == nil` / 사람 확인 | 3, 5 |
| R4 | 선택 시 WebView로 저장소 이동 | 2절 WebView, 4절 `GitHubRepo.htmlURL`, 5절 전환표, 6절 P12 | Data: `html_url` 매핑·잘못된 항목 제외 / 사람 확인 | 3, 5 |
| O1 | 스크롤 중간에 다음 페이지 미리 호출 | 2절 요청 시점·페이지 상한, 6절 P5~P9, `NextPageState` | Presentation: P5, P6, P7, P8, P8a, P9 / 사람 확인 | 4, 5 |
| O2 | 다음 페이지 로딩 상태 표시 | 5절 목록 하단, `NextPageState.loading` | Presentation: P5(`.loading`) / 사람 확인 | 4, 5 |
| Endpoint | `GET https://api.github.com/search/repositories?q={keyword}&page={page}` | 1절, 4절 Data 요청 | Data: 요청 URL·쿼리·인코딩 | 3 |

### B. 요구사항 안의 불일치
- Endpoint는 요구사항 1 아래에 적혀 있지만 결과를 불러오는 것은 이 문서의 범위다. 이 문서에서 다룬다.
- 요구사항은 결과 화면을 별도 화면처럼 부르지만, 예시 이미지(example-2.png)에서는 `Search` 화면의 검색창 아래에 결과가 보인다. 예시 이미지를 따라 같은 화면의 결과 모드로 구현한다.

### C. 열린 질문
- 없음.

### D. 변경 이력
| 날짜 | 내용 |
|---|---|
| 2026-12-08 | 최초 작성 |
| 2026-12-08 | plan-reviewer 지적 반영: P1 ViewModel당 1회 요청, P10을 웹 화면 이동 규칙으로 교체(기존 P10 삭제), P15 취소 시 `.idle`(4차에서 폐기), P8a 전부 중복 페이지 처리, ViewModel 동작 선언·설명 추가, 테스트 스위트 MainActor 격리(7절), 짝 문서 경계를 `SearchSubmission`으로 변경, 엔티티 선언의 `nonisolated` 표기와 세션 주입 서술을 규칙 문장으로 대체 |
| 2026-12-08 | plan-reviewer 재평가 반영: 페이지 상한을 성공한 페이지 수 기준으로 변경(`SearchPolicy` 선언), 결과 영역 이탈 = ViewModel 폐기로 고정하고 P15를 P11에 통합, 천 단위 쉼표 지역 무관 고정, P6·P9 문장 정리, P5 테스트 기준 명확화, `0개 저장소` 테스트 삭제, 단계별 확인 기준 통일, 테스트 더블 MainActor 격리, 단계별 커밋 규칙(0절)으로 마지막 커밋 단계 삭제 |
| 2026-12-08 | plan-reviewer 3차 반영: 취소는 `SearchError`로 바꾸지 않고 전파(4절), P11 테스트 추가, 항목 비었음 판단은 걸러낸 뒤 기준으로 통일(P3·P8·P8a), 테스트 없는 단계의 확인 방식(0절) |
| 2026-12-08 | plan-reviewer 4차 반영: P0 초기 상태·첫 페이지 전 다음 페이지 요청 금지, 걸러져 빈 다음 페이지는 종료(2절·P8), P4 테스트에 `items` 비어 있음 추가, P11을 추적표 R1 행으로 이동, iPad 레이아웃 범위 밖 명시. 취소 처리는 "상태 변화 없음"(4절·P11)으로 최종 확정되었고 2차의 "P15 취소 시 `.idle`"은 폐기됨 |
| 2026-12-08 | plan-reviewer 5차 반영: 취소는 `CancellationError`로 끝낸다는 계약과 Data·Domain 테스트, App이 결과 ViewModel 생성 수단을 검색 화면 View에 주입(6절), 다시 시도는 실패 상태에서만 동작, 403 단순화 명시, 폐기된 P15 이력 표시 |
| 2026-12-08 | plan-reviewer 6차 반영: P8을 1페이지 포함 모든 성공 페이지에 적용(30개 이하 테스트 추가), 테스트 타깃은 외부 패키지를 import하지 않고 Repository 생성자는 Foundation 타입만으로 가짜 응답 주입 가능(4절·3절 점검·1단계), 결과 없음·다음 페이지 실패 사람 확인 추가, 인코딩 테스트 관찰 대상 명확화, P1 문장 정리 |
| 2026-12-08 | plan-reviewer 7차 반영: P8a 자동 요청 중 `.loading`과 P7~P9 적용, `totalCountText` 테스트를 고정 문자열 비교로 한정 |
| 2026-12-08 | plan-reviewer 8차 반영: 3절 점검에 Presentation의 구체 Repository·UseCase 생성 금지 항목 추가, 단계별 점검이 짝 문서 3절 점검을 포함함을 명시, `SearchPolicy` 값 출처 표시, 추적표 R1 행의 P11 근거 명확화 |
| 2026-12-08 | plan-reviewer 9차 반영: P11 테스트를 "참조 해제 시 Fake가 취소를 관찰"로 한정, 7절에 최소 배포 버전 iOS 17.0 명시, 짝 문서 의존을 5단계로 한정, P10 사람 확인 항목 추가 |
| 2026-12-08 | 사용자 승인 |
| 2026-12-08 | iOS 17.4(iPhone 15 Pro) 시뮬레이터 확인 추가: 9절 명령, 8절 사람 확인, 10절 5단계 확인 기준 |
| 2026-12-08 | 17.0에 가장 가까운 설치 런타임이 17.2이므로 추가 확인 시뮬레이터를 iOS 17.4에서 iOS 17.2(iPhone 15 Pro)로 변경 |
| 2026-12-08 | `docs/requirements/`가 저장소에서 제외되어 요구사항 원문·예시 이미지 링크를 일반 텍스트(경로 표기)로 변경 |
| 2026-12-08 | 7절 격리 기준 변경: Domain·Data는 `nonisolated`, Presentation·App은 MainActor. 이유: Domain이 실행 맥락(UI 액터)에 의존하지 않도록(Clean Architecture). 테스트 격리 문장도 MainActor 타입을 다루는 스위트로 한정 |
| 2026-12-09 | 패키지 버전 규칙 변경: Alamofire·Kingfisher를 Up to Next Major(5.x, 8.x)에서 Exact Version(5.12.2, 8.17.1)으로 고정(2절, 10절 1단계) |
| 2026-12-09 | API 호출을 Repository에서 분리: `Data/Network/`에 `GitHubAPI`(엔드포인트), `GitHubAPIClient`(요청 실행·오류 매핑) 추가, Repository는 `init(client:)`로 클라이언트 주입(3·4·7·8·10절). 사용자 결정 |
| 2026-12-10 | 3단계 평가 반영: URL 판단 기준(http·https scheme과 host가 있는 절대 URL), 2xx가 아닌 응답은 본문과 무관하게 오류, 작업 취소 없는 `URLError.cancelled`는 `.network`(4절), 7절 "구현 단계에서 확인" 결과 기록, 8절 Data 테스트 경계 추가, 3절 트리에 `SearchPolicy`·DTO 이름 추가 |
| 2026-12-10 | `SearchResultViewModel`을 State/Action(`send`) 형태와 `ObservableObject` + `@Published`로 변경(짝 문서와 형태 통일, 2·6절), 요청 작업 `task` 노출과 `send` 안 즉시 상태 변화 규칙 추가(6절), Presentation 테스트 더블을 즉시 응답 Fake와 작업 완료 대기 방식으로 변경, P11 테스트를 "요청 작업이 취소됨"으로 변경(8절). 사용자 결정 |
| 2026-12-10 | 4단계 평가 반영: `SearchResultViewModel`의 `keyword`를 외부에 노출하지 않음(6절 선언에 `private let keyword`, `private let useCase` 표기). 외부에서 읽는 곳이 없음. 사용자 결정 |
| 2026-12-10 | 결과 ViewModel 생성 수단을 팩토리 객체로 구체화: Presentation에 `SearchResultViewModelFactory` 프로토콜, App에 `DefaultSearchResultViewModelFactory` 구현, `SearchView` 생성자로 주입(3·6절). 사용자 결정 |
| 2026-12-11 | 5단계 시뮬레이터 확인 반영: 검색창이 활성인 채로 push하면 검색 상태 종료로 결과 모드가 풀리던 문제(P10 위반) 재현. P10에 "검색 상태 종료를 취소로 보지 않는다" 추가, 짝 문서 6절 `취소` 행 수정. 사용자 결정 |
| 2026-12-11 | 5단계 평가 반영: 웹 화면 페이지 로딩 표시를 범위에 포함(1절 범위 밖에서 제외, 2절 WebView 행, 8절 사람 확인). 오류 처리와 앞으로/뒤로 버튼은 계속 범위 밖. 사용자 결정 |
| 2026-12-11 | 화면 이동·의존성 전달 리팩토링 반영([navigation-coordinator-plan.md](navigation-coordinator-plan.md), 이슈 #29): 결과 ViewModel 팩토리를 App으로 이동하고 `AppCoordinator`가 결과 ViewModel을 보관(3·6절), 행 선택은 `SearchResultCoordinator`로 알림·화살표 없음(2·5절) |
| 2026-12-11 | 결과 목록 스크롤 시 키보드 내림([dismiss-keyboard-on-scroll-plan.md](dismiss-keyboard-on-scroll-plan.md), 이슈 #31): 5절 전환표·8절 사람 확인에 한 줄씩. 최근 검색·자동완성 목록에는 적용하지 않음. 사용자 결정 |
| 2026-12-12 | 이슈 #33 반영: 썸네일을 표시 크기로 줄여 디코딩·캐시(2절), 8절 사람 확인, 10절 6단계. 사용자 결정 |
