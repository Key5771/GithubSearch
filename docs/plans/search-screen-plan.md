# 검색 화면 구현 계획 (요구사항 1)

> 짝 문서: [search-result-plan.md](search-result-plan.md) (요구사항 2. 검색 결과 화면). 이 문서를 먼저 구현한다.

## 0. 진행 방식
- 10절의 단계를 순서대로 하나씩 진행한다. 한 단계의 확인 기준을 모두 통과해야 다음 단계로 넘어간다.
- 각 단계는 테스트를 먼저 쓰고, 실패(선언만 있는 상태의 컴파일 실패 포함)를 확인한 뒤 구현한다. 단위 테스트 대상이 없는 단계(4단계: View·조립·파일 이동)는 확인 기준의 빌드·전체 테스트·사람 확인으로 대신한다.
- 계획에 없는 화면·기능·계약(프로토콜 요구사항, 모델 필드, 상태 케이스)·외부 의존을 추가하지 않는다. 필요하면 멈추고 계획 수정을 제안한다.
- 모호하면 추측하지 않고 질문한다. 경고·오류를 덮지 않고 원인을 보고한다.
- `project.pbxproj`를 직접 편집하지 않는다. 설정 변경은 "(나)" 작업으로 사람에게 요청한다.
- 커밋·브랜치·PR은 사람이 한다(나). 각 단계의 확인 기준을 통과하면 그 단계를 커밋한다. AI는 커밋 메시지만 제안한다.
- AI 활용 기록은 단계마다 `/prompt-log`로 `docs/prompts/`에 남긴다.

## 1. 목표와 범위

요구사항 출처: `docs/requirements/requirements.md` "요구사항 1. 검색 화면", 예시 이미지 `docs/requirements/images/example-1.png`

### 필수
| ID | 요구사항 (원문) |
|---|---|
| R1 | 검색어 입력 후, 검색 결과를 보여줍니다. |
| R2 | 검색어가 비어있을 시, 최근 검색어를 최대 10개까지 보여줍니다. |
| R3 | 최근 검색어는 날짜 기준으로 내림차순 정렬합니다. |
| R4 | 최근 검색어 ‘삭제’ 또는 ‘전체 삭제’가 가능합니다. |
| R5 | 최근 검색 내역은 앱 재시작 시에도 유지됩니다. |
| R6 | 최근 검색어 선택 시, 검색 결과를 보여줍니다. |

### 추가 구현
| ID | 요구사항 (원문) |
|---|---|
| O1 | 검색어 입력 시, 자동완성을 보여줍니다. |
| O2 | 자동완성 노출 시, 검색 날짜를 같이 보여줍니다. |
| O3 | 자동완성은 최근 검색어에서 추출하여 사용합니다. |

### 이 문서와 짝 문서의 경계
- 이 문서: 검색창, 최근 검색어(저장·표시·삭제), 자동완성, 화면 모드 전환(최근 검색 / 자동완성 / 결과), 결과 모드로 들어갈 때 넘기는 검색어.
- 짝 문서: GitHub API 호출, 결과 목록·총 개수, 다음 페이지, WebView.
- R1·R6의 "검색 결과를 보여줍니다"는 이 문서에서 **결과 모드로 전환하고 제출한 검색어를 결과 영역에 넘기는 것**까지 구현한다.
  결과 영역은 짝 문서 구현 전까지 제출한 검색어만 보여 주는 임시 화면이며, 짝 문서 5단계에서 실제 결과 목록으로 바뀐다.

### 범위 밖
- GitHub API 호출, 결과 목록 표시, 페이징, WebView (짝 문서)
- 최근 검색어 편집·고정, 기기 간 동기화
- 서버 기반 자동완성(자동완성은 최근 검색어에서만 추출한다)
- iPad 전용 레이아웃 (지원 기기 설정은 그대로 두고 같은 화면을 쓴다)
- UI 테스트(XCUITest) 작성. 템플릿 UI 테스트 파일은 건드리지 않는다

## 2. 기술 결정

| 항목 | 결정 | 이유 |
|---|---|---|
| UI | SwiftUI | 프로젝트가 SwiftUI 템플릿으로 만들어져 있다 |
| 아키텍처 | MVVM + Clean (Presentation / Domain(Entity·UseCase·Repository 프로토콜) / Data) | 사용자 결정. 정책(정렬·개수·중복·필터)을 UseCase에 모아 화면과 저장 방식에서 분리한다 |
| 의존성 주입 | 생성자 주입. 조립은 App 계층에서 한 곳에서만 한다 | 테스트에서 프로토콜 자리에 테스트 더블을 넣기 위해 |
| 최근 검색어 저장 | UserDefaults + Codable | 사용자 결정. 데이터가 작고(문자열+날짜, 최대 10개) 구조가 단순하다 |
| 저장 개수 | 최대 10개만 저장한다 | 사용자 결정. 표시 개수와 같아 규칙이 단순하다. 자동완성 후보도 이 10개 안에서 나온다 |
| 중복 처리 | 앞뒤 공백을 뺀 검색어가 **대소문자 무시로 같으면** 기존 항목을 지우고, 방금 입력한 표기·시각으로 맨 앞에 둔다 | 사용자 결정. GitHub 검색은 대소문자를 구분하지 않는다 |
| 검색 실행 시점 | 키보드의 검색(제출) 버튼, 최근 검색어 선택, 자동완성 항목 선택 | 예시 이미지에서 입력 중에는 자동완성이 보이므로 입력만으로는 검색하지 않는다 |
| 최근 검색어 저장 시점 | 검색을 실행하는 순간(결과 도착 여부와 무관) | 검색 실패와 상관없이 사용자가 검색한 기록이 남아야 한다 |
| 현재 시각 | UseCase가 현재 시각을 `() -> Date` 클로저로 주입받는다 | 테스트에서 날짜 정렬·표시를 고정된 값으로 검증하기 위해 |
| 외부 라이브러리 | 이 문서 범위에서는 쓰지 않는다 (Alamofire·Kingfisher는 짝 문서에서 추가) | 최근 검색어·자동완성은 Foundation·SwiftUI로 충분하다 |
| 테스트 | Swift Testing (`GithubSearchTests` 타깃) | 프로젝트에 이미 구성돼 있다 |
| 상태 관리 | `SearchViewModel`은 `State` + `Action`(`send`) 단방향, `ObservableObject` + `@Published` | 사용자 결정 |
| 시스템 문구 언어 | 개발 지역(`developmentRegion`)을 `ko`로 두고 현지화 폴더(`.lproj`, String Catalog)는 두지 않는다 | 사용자 결정. 검색창 `취소` 같은 시스템 버튼 문구를 기기 언어와 관계없이 예시 이미지와 같은 한국어로 보이게 한다. 현지화 리소스(예: `en`)를 추가하면 그 언어 기기에서 시스템 문구가 바뀌므로 다시 확인한다 |

### 이름 규칙
- 프로젝트 `GithubSearch`, 앱 타깃 `GithubSearch`, 단위 테스트 타깃 `GithubSearchTests`, 스킴 `GithubSearch`.
- 테스트 더블은 테스트 타깃에만 둔다.

## 3. 디렉터리 구조와 의존 규칙

```
GithubSearch/
├── App/                 # @main, 의존성 조립(AppAssembly), AppCoordinator·AppRoute·ViewModel 팩토리(이동·의존성 전달 계획 3절)
├── Domain/
│   ├── Entities/        # RecentSearch
│   ├── Interfaces/      # Repository 프로토콜
│   └── UseCases/        # UseCase 프로토콜과 기본 구현
├── Data/
│   └── Persistence/     # UserDefaults 기반 RecentSearchRepository 구현
└── Presentation/
    ├── Search/          # 검색 화면 View, SearchViewModel, SearchCoordinator(프로토콜)
    └── Common/          # 날짜 표시 형식 등 화면 공용
GithubSearchTests/
├── App/                 # AppCoordinator 테스트 (이동·의존성 전달 계획 8절)
├── Domain/
├── Data/
├── Presentation/
└── TestDoubles/
```
- 앱·테스트 타깃은 폴더 동기화(File System Synchronized Group)를 쓰므로 폴더·파일 추가에 `project.pbxproj` 편집이 필요 없다.
- 템플릿의 `ContentView.swift`는 검색 화면으로 대체하고, `GithubSearchApp.swift`(`@main`)는 `App/`으로 옮긴다.
- 템플릿 단위 테스트 파일 `GithubSearchTests.swift`(비어 있는 example 테스트)는 삭제한다.

### 의존 방향
```
App ──▶ Presentation ──▶ Domain ◀── Data
 └──────────────────────────────────▶ Data
```
- Domain은 Foundation 외에 아무것도 import하지 않고, Presentation·Data 타입을 참조하지 않는다.
- Presentation은 Domain만 참조한다. Data 타입을 참조하지 않는다.
- Data는 Domain만 참조한다. SwiftUI를 import하지 않는다.
- 구체 타입(Default UseCase, UserDefaults Repository)을 생성하는 곳은 App뿐이다.

### 점검 방법 (단일 모듈이라 컴파일러가 강제하지 않으므로 단계마다 확인)
- `grep -rn "import SwiftUI" GithubSearch/Domain GithubSearch/Data` 결과가 없다.
- `grep -rln "UserDefaults" GithubSearch | grep -v "/Data/\|/App/"` 결과가 없다.
- `grep -rn "Default[A-Za-z]*UseCase(\|Defaults[A-Za-z]*Repository(" GithubSearch/Presentation` 결과가 없다.

## 4. 계층별 내용

### Domain
```swift
struct RecentSearch: Equatable, Sendable {
    let keyword: String      // 사용자가 마지막으로 입력한 표기 그대로 (앞뒤 공백 제거)
    let searchedAt: Date     // 마지막으로 검색한 시각
}

protocol RecentSearchRepository {
    func load() -> [RecentSearch]
    func save(_ searches: [RecentSearch])
}

protocol RecentSearchUseCase {
    /// 날짜 내림차순, 최대 10개
    func recentSearches() -> [RecentSearch]
    /// 공백만 있는 검색어는 무시한다
    func add(keyword: String)
    /// 대소문자 무시로 같은 검색어를 지운다
    func delete(keyword: String)
    func deleteAll()
    /// 입력(앞뒤 공백 제거)을 포함하는 최근 검색어, 대소문자 무시, 날짜 내림차순. 공백뿐인 입력은 빈 목록
    func suggestions(for input: String) -> [RecentSearch]
}
```
- 기본 구현 `DefaultRecentSearchUseCase`는 `RecentSearchRepository`와 현재 시각 `() -> Date`를 생성자로 받는다.
- 저장 정책(정렬·10개 제한·중복 교체)은 UseCase가 책임진다. Repository는 받은 목록을 그대로 저장하고 그대로 돌려준다.
- 앱 실행 중 최근 검색어 목록의 기준은 UseCase가 가진 목록이다.

### Data
- `DefaultsRecentSearchRepository`는 `RecentSearchRepository`를 따르며, 사용할 `UserDefaults` 인스턴스를 생성자로 받는다(테스트는 별도 suite를 쓴다).
- 저장 형식(키 이름, 인코딩 구조)은 Data 계층 안의 결정이며 다른 계층에 노출하지 않는다.

### 오류 정책
| 상황 | 동작 |
|---|---|
| 저장된 데이터가 없거나 읽을 수 없음(디코딩 실패) | 빈 목록으로 취급한다. 오류를 화면에 보이지 않는다 |
| 저장(인코딩) 실패 | 화면에 오류를 보이지 않는다. 앱 실행 중에는 UseCase가 가진 목록(바뀐 상태)이 그대로 보이고, 재시작 후에는 마지막으로 저장에 성공한 목록이 보인다 |

## 5. 화면 구성과 전환

화면은 하나(`Search`)이며 검색창 아래 영역이 모드에 따라 바뀐다. 내비게이션 스택은 App이 구성하고 검색 화면은 그 첫 화면이다(이동·의존성 전달 계획 2절). 배치와 모양은 예시 이미지 `docs/requirements/images/example-1.png`를 따른다.

| 영역 | 내용 |
|---|---|
| 상단 | 큰 제목 `Search`. 검색창에 포커스가 없을 때 보이고, 포커스 중에는 예시 이미지 오른쪽처럼 숨는다(사람 확인) |
| 검색창 | 자리 표시 문구 `저장소 검색`. 검색창에 포커스가 있는 동안 `취소` 버튼이, 글자가 있는 동안 지우기 버튼이 보인다(예시 이미지 오른쪽) |
| 최근 검색 모드 | 제목 `최근 검색`, 최근 검색어 목록(검색어와 그 바로 옆의 삭제 `×` 버튼), 목록 아래 오른쪽의 `전체삭제` 버튼. 날짜는 표시하지 않는다 (예시 이미지 왼쪽) |
| 자동완성 모드 | 후보 목록. 행마다 왼쪽에 검색어, 오른쪽에 검색 날짜 `MM. dd.` 형식 (예: `03. 09.`) (예시 이미지 오른쪽) |
| 결과 모드 | 결과 영역. 짝 문서의 결과 목록이며, 검색 화면은 이 화면을 `SearchCoordinator`에서 받는다(이동·의존성 전달 계획 2절) |

| 어디서 | 무엇을 하면 | 결과 |
|---|---|---|
| 검색창 | 글자를 입력 | 자동완성 모드 |
| 검색창 | 모두 지움 | 최근 검색 모드 |
| 검색창 | 키보드 검색 버튼 | 결과 모드, 결과 영역에 검색어를 넘긴다 |
| 최근 검색 목록 | 검색어 선택 | 검색창에 그 검색어가 들어가고 결과 모드, 키보드가 내려간다. 검색창이 비활성(검색 홈)이었으면 활성 상태가 되고, 이때는 키보드가 올라와도 된다(S21) |
| 최근 검색 목록 | `×` | 그 검색어만 삭제 |
| 최근 검색 목록 | `전체삭제` | 삭제 확인 Alert을 띄운다. 확인하면 모두 삭제, 취소하면 그대로 |
| 자동완성 목록 | 후보 선택 | 검색창에 그 검색어가 들어가고 결과 모드, 키보드가 내려간다 |
| 검색창 | `취소` | 검색창이 비고 키보드가 내려가며 최근 검색 모드 |

## 6. 상태 처리

```swift
enum SearchMode: Equatable {
    case recent
    case autocomplete
    case result(SearchSubmission)
}

struct SearchSubmission: Equatable {
    let id: Int          // 제출마다 이전 제출과 다른 값 (같은 검색어 재제출도 구분)
    let keyword: String  // 앞뒤 공백을 제거한 검색어
}

@MainActor
final class SearchViewModel: ObservableObject {
    struct State {
        var query: String = ""                    // 검색창 텍스트
        var recentSearches: [RecentSearch] = []   // 최근 검색 모드 목록
        var suggestions: [RecentSearch] = []      // 자동완성 모드 목록
        var mode: SearchMode = .recent            // 화면 아래 영역 모드
        var isDeleteAllConfirmationPresented = false  // 전체삭제 확인 표시 여부 (S18~S20)
    }

    enum Action {
        case onAppear
        case queryChanged(String)
        case submit
        case select(keyword: String)
        case delete(keyword: String)
        case deleteAllTapped
        case deleteAll
        case deleteAllCancelled
        case cancel
    }

    @Published private(set) var state: State
    func send(_ action: Action)
}
```
- `SearchViewModel`은 `RecentSearchUseCase`만 생성자로 받는다.
- 화면은 `send(_:)`로 동작을 보내고 `state`만 읽는다. 동작 규칙(S1~S21)의 `query`, `recentSearches`, `suggestions`, `mode`, `isDeleteAllConfirmationPresented`는 `state`의 같은 이름 필드를 가리킨다. 검색창 입력은 `.queryChanged`로 보낸다.

```swift
// Presentation/Common: 자동완성 날짜 표시 문구
enum SearchDateText {
    static func text(for date: Date) -> String   // "MM. dd." (기기 시간대 기준), 예: "03. 09."
}
```

### 사용자 동작
| 동작 | Action | 설명 |
|---|---|---|
| 화면 진입 | `.onAppear` | 저장된 최근 검색어를 불러온다 |
| 검색어 변경 | `.queryChanged(String)` | `query` 변경 |
| 검색 제출 | `.submit` | 키보드 검색 버튼 |
| 검색어 선택 | `.select(keyword:)` | 최근 검색어 또는 자동완성 후보 선택 (검색어 문자열을 받는다) |
| 최근 검색어 삭제 | `.delete(keyword:)` | 검색어 하나 |
| `전체삭제` 버튼 | `.deleteAllTapped` | 삭제 확인을 요청한다 |
| 전체 삭제 확인 | `.deleteAll` | 확인 Alert의 삭제 |
| 전체 삭제 취소 | `.deleteAllCancelled` | 확인 Alert의 취소 |
| 취소 | `.cancel` | `취소` 버튼. 화면은 `.cancel`을 보내지 않는다: `취소`를 누르면 시스템이 검색어를 비우고 키보드를 내리므로 `.queryChanged("")`로 S14가 성립한다. 검색 상태 종료(`isPresented == false`)는 화면 전환(push)으로도 일어나므로 취소로 보지 않는다 (결과 문서 P10) |

### 동작 규칙
- S1. 앱을 처음 열면 `mode == .recent`이고, `recentSearches`는 저장된 최근 검색어를 날짜 내림차순으로 최대 10개 담는다.
- S2. `query`가 비었거나 공백뿐이면 `mode == .recent`이다.
- S3. `query`(앞뒤 공백 제거)가 비어 있지 않고 결과 모드가 아니면 `mode == .autocomplete`이고, `suggestions`는 그 문자열을 **포함하는** 최근 검색어를 대소문자 무시, 날짜 내림차순으로 담는다. 일치하는 것이 없으면 빈 목록이다.
- S4. 검색 제출 시 `query`(앞뒤 공백 제거)가 비어 있으면 아무 일도 일어나지 않는다(모드·최근 검색어 그대로).
- S5. 비어 있지 않은 검색어를 제출하면 `mode == .result(제출)`이 되고(제출의 `keyword`는 공백 제거한 검색어), 그 검색어가 현재 시각으로 최근 검색어 맨 앞에 저장된다. 검색창의 `query`도 공백 제거한 검색어로 바뀐다.
- S6. 대소문자 무시로 같은 검색어가 이미 있으면 기존 항목이 사라지고, 새 표기·새 시각으로 맨 앞에 하나만 남는다.
- S7. 저장 후 11개가 되면 가장 오래된 항목이 지워져 10개가 된다.
- S8. 최근 검색어나 자동완성 후보를 선택하면 `query`가 그 검색어가 되고 S5·S6과 같이 처리된다(날짜가 갱신된다).
- S9. 결과 모드에서 `query`를 바꾸면 결과 모드를 벗어난다(S2·S3에 따라 최근 검색 또는 자동완성). 원래 검색어로 되돌려도 다시 제출해야 결과 모드가 된다. 제출·선택(S5·S8)이 바꾸는 `query`는 이 규칙의 대상이 아니며, 결과 모드에 들어간 뒤 사용자가 직접 바꾼 경우에만 적용한다.
- S10. 같은 검색어를 다시 제출하면 `mode`는 이전과 다른 `SearchSubmission`을 담은 `.result`가 되고, 결과 영역은 처음부터 새 검색으로 시작한다(짝 문서의 1페이지부터).
- S11. 최근 검색어 삭제 시 해당 항목만 `recentSearches`에서 사라지고, 앱을 다시 열어도 돌아오지 않는다.
- S12. 전체 삭제 시 `recentSearches`가 비고, 앱을 다시 열어도 비어 있다.
- S13. 최근 검색어가 바뀌면(저장·삭제·전체 삭제) `recentSearches`와 이후 자동완성 후보에 바로 반영된다. 예: 검색 후 `취소`하면 방금 검색한 검색어가 최근 검색 맨 앞에 보인다.
- S14. 취소 시 `query`가 비고 `mode == .recent`가 된다.
- S15. 최근 검색어가 하나도 없으면 최근 검색 영역(제목 `최근 검색`, `전체삭제` 포함)을 표시하지 않는다.
- S16. 앱을 종료했다 다시 열어도 최근 검색어 목록(검색어, 날짜, 순서)이 같다.
- S18. `전체삭제`를 누르면 `isDeleteAllConfirmationPresented == true`가 되고, 최근 검색어는 그대로다.
- S19. 확인에서 삭제하면 S12대로 모두 지워지고 `isDeleteAllConfirmationPresented == false`가 된다.
- S20. 확인에서 취소하면 최근 검색어는 그대로이고 `isDeleteAllConfirmationPresented == false`가 된다. `×` 삭제(S11)는 확인 없이 바로 지운다.
- S21. 검색창이 비활성인 검색 홈(큰 제목 `Search`)에서 최근 검색어를 선택하면, 결과 모드가 되면서 검색창이 활성 상태가 된다: 큰 제목이 숨고 `취소` 버튼이 보인다. 키보드는 올라와도 된다. 이때 `취소`를 누르면 S14대로 검색창이 비고 최근 검색 모드가 된다. 검색창 활성 여부는 화면이 다루는 표시 상태이며 ViewModel 상태에 두지 않는다.
- S17. 자동완성 행의 날짜는 그 검색어의 `searchedAt`을 `MM. dd.` 형식으로 보여 준다(예: 3월 9일 → `03. 09.`).

## 7. 동시성 규칙
실제 빌드 설정(앱 타깃): `SWIFT_VERSION = 6.0`, `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, `SWIFT_APPROACHABLE_CONCURRENCY = YES`, Xcode 26.0.1(Swift 6.2). 최소 배포 버전 `IPHONEOS_DEPLOYMENT_TARGET = 17.0`(모든 타깃)이며, iOS 17.0보다 높은 OS에서만 쓸 수 있는 API는 쓰지 않는다.

### 계층별 격리
| 계층 | 격리 | 이유 |
|---|---|---|
| Domain (`RecentSearch`, `RecentSearchRepository`, `RecentSearchUseCase`, `DefaultRecentSearchUseCase`) | `nonisolated` | Domain은 실행 맥락(UI 액터)에 의존하지 않는다. MainActor는 Presentation의 사정이므로 안쪽 계층의 계약에 넣지 않는다 |
| Data (`DefaultsRecentSearchRepository`) | `nonisolated` | `nonisolated` 프로토콜인 `RecentSearchRepository`를 따른다 |
| Presentation (`SearchViewModel`, View, `SearchDateText`) | MainActor (기본 격리) | 화면 상태는 UI 액터에서 다룬다 |
| App | MainActor (기본 격리) | |

- 앱 타깃은 기본 격리가 MainActor이므로, Domain·Data의 타입 선언에는 `nonisolated`를 명시한다.
- `nonisolated`는 실행 위치를 바꾸지 않는다. 이 문서의 Domain·Data 작업은 모두 동기 작업이며, 호출한 쪽(MainActor인 ViewModel)에서 그대로 실행된다.
- `RecentSearch`는 값 타입이며 `Sendable`을 만족한다. UseCase·Repository 구현은 `Sendable`을 요구하지 않는다(ViewModel 안에서만 쓰며, 액터 사이에서 공유하지 않는다).
- 금지: `@preconcurrency import`, `nonisolated(unsafe)`, `@unchecked Sendable`, `DispatchQueue.main.async`, `Task.detached`로 경고를 피하는 것. 경고가 나면 원인을 보고한다.

### 테스트 타깃
- 테스트 타깃(`GithubSearchTests`)에는 `SWIFT_DEFAULT_ACTOR_ISOLATION` 설정이 없어 기본 격리가 nonisolated다. 설정은 바꾸지 않는다.
- Domain·Data 테스트와 Domain 프로토콜을 따르는 테스트 더블은 별도 격리 표기 없이 둔다.
- MainActor 타입(`SearchViewModel`, `SearchDateText`)을 다루는 테스트 스위트는 MainActor에 격리한다.

## 8. 테스트

### Domain — `DefaultRecentSearchUseCase` (테스트 더블: `RecentSearchRepository`를 메모리 Fake로, 현재 시각 `() -> Date`를 고정 값으로 대체)
- 날짜 내림차순으로 돌려준다 (S1)
- 저장된 것이 10개를 넘어도 10개만 돌려준다 (S1)
- 추가한 검색어가 주입한 시각으로 맨 앞에 온다 (S5)
- 앞뒤 공백이 제거된 표기로 저장된다 (S5)
- 공백뿐인 검색어는 저장하지 않는다 (S4)
- 대소문자만 다른 검색어를 추가하면 하나만 남고 새 표기·새 시각이다 (S6)
- 11번째 추가 시 가장 오래된 항목이 지워진다 (S7)
- 삭제는 해당 항목만 지운다(대소문자 무시) (S11)
- 전체 삭제 후 빈 목록 (S12)
- 자동완성: 후보는 최근 검색어 중에서만 나온다, 포함 일치, 대소문자 무시, 날짜 내림차순, 일치 없으면 빈 목록, 입력의 앞뒤 공백 무시, 공백뿐인 입력은 빈 목록 (S3)
- Repository 저장이 반영되지 않아도(저장 실패를 흉내 내는 Fake) 앱 실행 중 목록에는 추가·삭제가 반영된다 (오류 정책)
- 변경 내용이 Repository에 저장된다 (S11, S12, S16)

### Data — `DefaultsRecentSearchRepository` (테스트마다 별도 UserDefaults suite, 테스트 후 제거)
- 저장한 목록을 새 인스턴스가 같은 검색어·날짜·순서로 읽는다 (S16)
- 저장된 값이 없으면 빈 목록 (오류 정책)
- 읽을 수 없는 데이터가 있으면 빈 목록 (오류 정책)

### Presentation — `SearchViewModel` (테스트 더블: `RecentSearchUseCase`를 Fake로 대체)
- 동작은 `send(_:)`로 보내고 결과는 `state`의 필드로 확인한다.
- 화면 진입 후 `mode == .recent`, `recentSearches`가 UseCase 결과와 같다 (S1)
- `query`가 공백뿐이면 `.recent` (S2)
- `query` 입력 시 `.autocomplete`, `suggestions`가 입력에 맞는 후보다 (S3)
- 빈 검색어 제출은 모드와 저장에 변화가 없다 (S4)
- 제출 시 `.result`이고 제출의 `keyword`가 공백 제거된 검색어, 저장 요청 (S5)
- 같은 검색어를 다시 제출하면 `.result`에 담긴 제출이 이전과 다르다 (S10)
- 결과 모드에서 입력을 바꿔 자동완성 후보를 선택하면 그 후보 검색어의 `.result`가 된다 (S8, S9)
- 제출·선택 후 `recentSearches`가 UseCase가 돌려주는 최신 목록과 같다 (S13). 정렬·맨 앞 추가 정책은 Domain 테스트에서만 확인한다
- 최근 검색어·자동완성 후보 선택 시 `query`가 그 검색어이고 `.result`, 저장 요청 (S8)
- 결과 모드에서 `query`를 바꾸면 `.result`가 아니고, 원래 값으로 되돌려도 `.result`가 아니다 (S9)
- 제출·선택 직후 같은 `query`가 다시 들어와도 `.result`가 유지된다 (S9 예외)
- 삭제·전체 삭제 후 `recentSearches`가 UseCase가 돌려주는 최신 목록과 같다 (S11, S12)
- `전체삭제`를 누르면 확인이 표시되고 최근 검색어는 그대로다 (S18)
- 확인에서 삭제하면 모두 지워지고 확인이 닫힌다 (S12, S19)
- 확인에서 취소하면 아무것도 지우지 않고 확인이 닫힌다 (S20)
- 저장·삭제 후 `suggestions`가 UseCase가 돌려주는 최신 후보와 같다 (S13)
- 앞뒤 공백이 있는 검색어를 제출하면 `query`가 공백 제거한 값이 된다 (S5)
- 취소 시 `query == ""`, `.recent` (S14)
- 결과 모드에서 `query`가 `""`로 바뀌면 `query == ""`, `.recent`이고 `recentSearches`가 UseCase가 돌려주는 최신 목록과 같다 (S9, S13, S14. 화면의 취소 경로: 6절 `취소` 행)
- `SearchDateText`: 3월 9일 → `03. 09.`, 12월 25일 → `12. 25.` (S17). 테스트 입력 날짜는 실행 환경의 현재 달력·시간대로 만든다

### 사람이 시뮬레이터에서 확인
아래 항목은 iOS 26.0(iPhone 17 Pro)과 iOS 17.2(iPhone 15 Pro) 두 시뮬레이터에서 확인한다.
- 화면 배치가 예시 이미지(example-1.png)와 같은 구성이다 (제목, 검색창 문구, `최근 검색`, `×`, `전체삭제`, 자동완성 날짜 `MM. dd.`)
- 최근 검색어가 없을 때 최근 검색 영역이 보이지 않는다 (S15)
- 검색 후 앱을 완전히 종료하고 다시 열어도 최근 검색어가 같다 (S16, R5)
- 같은 검색어를 다시 제출하면 결과 영역이 새로 시작한다 (S10) — 임시 화면에서는 검색어 표시가 유지되는 것만 확인하고, 실제 동작은 짝 문서 5단계에서 확인한다
- `취소`를 누르면 키보드가 내려가고 최근 검색 모드가 된다 (S14)
- 최근 검색어·자동완성 후보를 선택하거나 앞뒤 공백이 있는 검색어를 제출한 직후, 결과 영역이 풀리지 않고 유지된다 (S9 예외)
- 키보드가 올라온 채 최근 검색어·자동완성 후보를 누르면 결과 모드가 되면서 키보드가 내려간다 (5절 전환표)
- 최근 검색 영역에서 `×`가 검색어 바로 옆에, `전체삭제`가 목록 아래 오른쪽에 있다 (5절 영역표, 예시 이미지)
- `전체삭제`를 누르면 확인 Alert이 뜨고, 삭제를 누르면 모두 지워지며 취소를 누르면 그대로다. `×`는 확인 없이 바로 지운다 (S18~S20, S11)
- 검색 홈(검색창 비활성)에서 최근 검색어를 누르면 결과가 보이고, 큰 제목이 숨고 `취소`가 보인다. `취소`를 누르면 최근 검색 모드로 돌아간다 (S21, S14)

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
| 0 | 프로젝트 생성, Swift 6 언어 모드, Default Actor Isolation MainActor | `project.pbxproj`에 7절 값이 있다 | 완료 |
| 1 | Domain: `RecentSearch`, `RecentSearchRepository`, `RecentSearchUseCase` 선언 → 8절 Domain 테스트 작성(실패 확인) → `DefaultRecentSearchUseCase` 구현 | Domain 테스트 전부 통과, 빌드 경고 없음, 3절 점검 통과 | 완료 |
| 2 | Data: 8절 Data 테스트 작성(실패 확인) → `DefaultsRecentSearchRepository` 구현 | Data 테스트 전부 통과, 빌드 경고 없음, 3절 점검 통과 | 완료 |
| 3 | Presentation: `SearchMode`, `SearchViewModel`, `SearchDateText` 선언 → 8절 Presentation 테스트 작성(실패 확인) → 구현 | ViewModel 테스트 전부 통과, 빌드 경고 없음, 3절 점검 통과 | 완료 |
| 4 | 검색 화면 View(5절 구성, 결과 모드는 임시 화면), App에서 의존성 조립, 템플릿 `ContentView` 대체, `@main` 파일을 `App/`으로 이동, 템플릿 단위 테스트 파일 삭제 | 빌드 성공, 전체 단위 테스트 통과, 빌드 경고 없음, 3절 점검 통과, iOS 17.2 시뮬레이터에서도 단위 테스트 통과, 8절 "사람이 시뮬레이터에서 확인" 항목을 두 시뮬레이터에서 (나)가 확인 | 완료 |
| 5 | 이슈 #33: 최근 검색 레이아웃 변경, 전체삭제 확인(S18~S20) 테스트 작성 → 구현, 검색 홈에서 최근 검색어 선택 시 검색창 활성(S21, 화면만) | 빌드 성공, Swift 경고 0개, 전체 단위 테스트 통과(두 시뮬레이터), 8절 "사람이 시뮬레이터에서 확인" 새 항목을 두 시뮬레이터에서 (나)가 확인 | 완료 |

## 부록

### A. 요구사항 추적표
| ID | 요구사항(원문 요지) | 반영 위치(절·타입·필드) | 테스트 | 단계 |
|---|---|---|---|---|
| R1 | 검색어 입력 후 검색 결과 표시 | 5절 전환표, 6절 S4·S5·S10, `SearchMode.result(SearchSubmission)` / 실제 결과 목록은 짝 문서 | Presentation: 제출 시 `.result`, 빈 검색어 제출, 재제출 구분 | 3, 4 (실제 결과는 짝 문서 5) |
| R2 | 검색어 비면 최근 검색어 최대 10개 | 6절 S1·S2·S7, `SearchViewModel.recentSearches`, `RecentSearchUseCase.recentSearches()` | Domain: 10개 제한·11번째 / Presentation: 공백이면 `.recent` | 1, 3 |
| R3 | 날짜 내림차순 | 4절 `RecentSearch.searchedAt`, 6절 S1·S5 | Domain: 날짜 내림차순, 맨 앞 추가 | 1 |
| R4 | 삭제·전체 삭제 | 4절 `delete(keyword:)`·`deleteAll()`, 5절, 6절 S11·S12 | Domain·Presentation: 삭제, 전체 삭제 | 1, 3, 4 |
| R5 | 재시작 후 유지 | 2절 UserDefaults, 4절 Data, 6절 S16 | Data: 새 인스턴스에서 같은 목록 / 사람 확인 | 2, 4 |
| R6 | 최근 검색어 선택 시 결과 표시 | 5절 전환표, 6절 S8 | Presentation: 선택 시 `.result` | 3, 4 |
| O1 | 입력 시 자동완성 | 6절 S3·S13, `SearchMode.autocomplete`, `SearchViewModel.suggestions` | Domain: 자동완성 / Presentation: 입력 시 `.autocomplete` | 1, 3, 4 |
| O2 | 자동완성에 검색 날짜 표시 | 5절 자동완성 행, 6절 S17, `RecentSearch.searchedAt`, `SearchDateText` | Presentation: `SearchDateText` 형식 / 사람 확인 | 3, 4 |
| O3 | 자동완성은 최근 검색어에서 추출 | 4절 `suggestions(for:)`, 6절 S3 | Domain: 자동완성 후보가 최근 검색어 중에서만 나온다 | 1 |

### B. 요구사항 안의 불일치
- 요구사항 1에 API Endpoint가 함께 적혀 있지만 API 호출 결과를 보여 주는 것은 요구사항 2의 내용이다. Endpoint는 짝 문서에서 다룬다.
- R2는 "최대 10개까지 보여줍니다"로 표시 개수만 정한다. 저장 개수는 사용자 결정으로 10개로 맞췄다(2절).

### C. 열린 질문
- 없음.

### D. 변경 이력
| 날짜 | 내용 |
|---|---|
| 2026-12-08 | 최초 작성 |
| 2026-12-08 | plan-reviewer 지적 반영: 테스트 스위트 MainActor 격리(7절), `SearchSubmission`으로 재제출 구분(S10), 앱 실행 중 목록 기준과 저장 실패 정책(4절), `@main` 이동·템플릿 테스트 삭제(3절·10절 4단계), S9의 S8 예외, O3 테스트 명시, ViewModel 동작 선언 추가, 이름 접두사 규칙 삭제 |
| 2026-12-08 | plan-reviewer 재평가 반영: 현재 시각 `() -> Date`, S13에 `recentSearches` 반영 추가, S9 예외 문장 삭제와 테스트 경로 수정, 단계별 확인 기준 통일, 테스트 더블 MainActor 격리, `취소`·지우기 버튼 표시 조건, 단계별 커밋 규칙(0절)으로 마지막 커밋 단계 삭제, 읽기 시점 서술 삭제 |
| 2026-12-08 | plan-reviewer 3차 반영: ViewModel 테스트는 UseCase가 돌려준 목록 반영만 확인(정렬은 Domain), 테스트 없는 단계의 확인 방식(0절), 제출 후 `query`를 공백 제거 값으로(S5) |
| 2026-12-08 | plan-reviewer 4차 ⚪ 반영: S9 적용 대상 한정, 큰 제목 표시 조건, `mode` 선언 형태 통일, 날짜 테스트의 시간대 규칙 |
| 2026-12-08 | 7절에 최소 배포 버전 iOS 17.0과 상위 OS 전용 API 금지 추가(짝 문서 9차 평가 지적과 맞춤) |
| 2026-12-08 | 사용자 승인 |
| 2026-12-08 | iOS 17.4(iPhone 15 Pro) 시뮬레이터 확인 추가: 9절 명령, 8절 사람 확인, 10절 4단계 확인 기준 |
| 2026-12-08 | 17.0에 가장 가까운 설치 런타임이 17.2이므로 추가 확인 시뮬레이터를 iOS 17.4에서 iOS 17.2(iPhone 15 Pro)로 변경 |
| 2026-12-08 | `docs/requirements/`가 저장소에서 제외되어 요구사항 원문·예시 이미지 링크를 일반 텍스트(경로 표기)로 변경 |
| 2026-12-08 | 7절 격리 기준 변경: Domain·Data는 `nonisolated`, Presentation·App은 MainActor. 이유: Domain이 실행 맥락(UI 액터)에 의존하지 않도록(Clean Architecture). 테스트 격리 문장도 MainActor 타입을 다루는 스위트로 한정 |
| 2026-12-08 | 자동완성 입력의 앞뒤 공백 제거를 UseCase 책임으로 명시(4절 `suggestions(for:)` 주석, 8절 Domain 자동완성 항목). 1단계 평가 지적 반영 |
| 2026-12-08 | Data Repository 이름을 `DefaultsRecentSearchRepository`로 변경(3절 점검 grep, 4·7·8·10절) |
| 2026-12-08 | `SearchViewModel`을 State/Action(`send`) 형태와 `ObservableObject` + `@Published`로 변경, 검색창 입력 Action `.queryChanged` 추가(2·6·8절) |
| 2026-12-09 | 8절 사람 확인에 "선택·공백 포함 제출 직후 결과 영역 유지(S9 예외)" 추가. 3단계 평가 지적 반영 |
| 2026-12-09 | 2절에 시스템 문구 언어(개발 지역 `ko`) 결정 추가, 8절 Presentation에 "제출·선택 직후 같은 `query` 재입력 시 `.result` 유지(S9 예외)" 추가. 4단계 평가 지적 반영 |
| 2026-12-11 | 결과 문서 5단계: 검색창이 활성인 채로 웹 화면을 push하면 시스템이 검색 상태를 끝내 `.cancel`이 가고 결과 모드가 풀리는 문제가 시뮬레이터에서 재현됨. 화면에서 검색 상태 종료 시 `.cancel`을 보내던 처리를 없애고, 취소는 검색어 비움(`.queryChanged("")`)으로 처리(6절 사용자 동작 표). `.cancel` 액션과 테스트는 유지. 사용자 결정 |
| 2026-12-11 | 8절 Presentation 테스트에 "결과 모드에서 `query`가 `""`로 바뀌면 `.recent`, 최신 `recentSearches`" 추가(화면의 실제 취소 경로). 결과 문서 5단계 평가 반영 |
| 2026-12-11 | 화면 이동·의존성 전달 리팩토링 반영([navigation-coordinator-plan.md](navigation-coordinator-plan.md), 이슈 #29): `SearchViewModel`은 App의 팩토리로 만들어 `AppCoordinator`가 소유, 결과 화면은 `SearchCoordinator`가 제공, 내비게이션 스택은 App이 구성(3·5절) |
| 2026-12-11 | 최근 검색어·자동완성 후보 선택 시 키보드 내림([dismiss-keyboard-on-scroll-plan.md](dismiss-keyboard-on-scroll-plan.md), 이슈 #31): 5절 전환표·8절 사람 확인. 사용자 결정 |
| 2026-12-12 | 이슈 #33 반영: 최근 검색 레이아웃(`×`는 검색어 옆, `전체삭제`는 목록 아래 오른쪽, 5절), 전체삭제 확인 Alert(`isDeleteAllConfirmationPresented`, `.deleteAllTapped`·`.deleteAllCancelled`, S18~S20, 5·6·8절, 10절 5단계). 사용자 결정 |
| 2026-12-12 | 이슈 #33 반영: 검색 홈에서 최근 검색어 선택 시 검색창 활성 상태로 전환(S21, 키보드는 올라와도 됨, 5·6·8절, 10절 5단계). 사용자 결정 |
