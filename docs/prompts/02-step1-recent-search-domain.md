# 02. 검색 화면 1단계: 최근 검색어 Domain

- 날짜: 2026-12-08
- 도구: Claude Code (Claude Opus 5.5), 스킬 `/step-tests`, `/prompt-log`, 서브에이전트 `implementation-reviewer`
- 관련 이슈·PR: [#7](https://github.com/Key5771/GithubSearch/issues/7)

## 목적

[search-screen-plan.md](../plans/search-screen-plan.md) 10절 1단계(Domain: `RecentSearch`, `RecentSearchRepository`, `RecentSearchUseCase`, `DefaultRecentSearchUseCase`)를 진행했다.
AI에게 인수조건(AC)과 계획 8절에 맞는 실패하는 테스트를 쓰게 하고, 구현 검토와 독립 평가에도 AI를 썼다.

## 프롬프트

테스트 작성:

> /step-tests 1

AI가 만든 파일에 머리 주석 추가:

> 파일 위의 placeholder는 추가해주세요. 아래와 같은 내용입니다.
>
> //  ContentView.swift / GithubSearch / Created by [이름] on 12/7/26. (Xcode 템플릿 머리 주석)

동시성 격리 질문과 결정:

> FakeRecentSearchRepository가 @MainActor로 선언된 이유가 무엇인가요?  
> 실제 UI 관련 로직이 아닌 경우 @MainActor로 선언할 이유는 없어보입니다.  
> SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor로 선언하면 모두 MainActor에서 실행되나요?  
> 일단 현재 작업 내용은 모두 MainActor로 격리되지 않아도 되는 부분인 것 같습니다.  
> plan 문서를 수정해서 커밋해두었습니다.

Repository 구현체:

> Repository의 구현체도 필요할 것으로 보이는데 Repository의 구현체를 기본 형식과 함께 생성해주세요.

구현 검토(코드 붙여 넣기 포함):

> 테스트 확인 완료했습니다.  
> (recentSearches() 구현 코드) 이렇게 구현하려고 했는데 오류가 발생하네요.  
> 현재 구현 확인해주세요. 이렇게 하면 되는걸까요?  
> 현재 구현 확인해주세요. 테스트 실패 케이스가 좀 있네요.  
> 현재 구현 다시 확인해주세요.

평가와 평가 반영:

> 1단계 평가  
> 평가 결과 나오면 알려주세요  
> 리뷰 내용 1번 반영했습니다. 1단계 다시 리뷰.  
> Xcode에서 테스트 실행해서 확인했습니다.  
> (가)로 진행합니다. 테스트 코드 추가해주세요.

테스트 실행 환경 문제:

> 테스트를 실행하면 아래와 같이 나오면서 실패하는데 원인이 무엇인가요?
>
> No matching device (90A5E852-E76E-4E48-9306-A07B43B12260) in set at /Users/[계정]/Library/Developer/XCTestDevices

> suggestion 수정을 진행했는데 테스트 실패하네요. 원인 분석해주세요.  
> 테스트 실행은 제가 진행할게요. 세션에서 실행하는 테스트와 꼬이면 제가 실행하면 계속 실패하고 있어서 실행은 제가 진행할게요.  
> 다시 실행했더니 테스트 전부 통과했습니다.

마무리:

> 현재 커밋 내역을 확인해주세요. 그리고 커밋 계획 알려주세요.  
> 계획 문서 업데이트, 프로토콜 주석 추가해주세요.  
> search-screen-plan.md 완료 처리해주세요.  
> search-screen-ac.md에 확인 완료된 내용은 완료 표시해주세요.  
> /prompt-log

## AI 결과 요약

- **테스트 작성** (`/step-tests 1`)
  - [DefaultRecentSearchUseCaseTests.swift](../../GithubSearchTests/Domain/DefaultRecentSearchUseCaseTests.swift): 처음 27개, 나중에 입력 공백 처리 테스트 2개를 더해 29개다.
  - 1단계 AC 15행(AC1-01, 03, 04, 05, 07, 08, 09, 12, 13, 14, 15, 17, 24, 27, 28)과 계획 8절 Domain 항목을 테스트로 옮겼다.
  - 빈 껍데기만으로 통과하는 약한 테스트가 생기지 않게, Given을 `#require`로 먼저 확인하도록 썼다.
  - 테스트 더블: [FakeRecentSearchRepository.swift](../../GithubSearchTests/TestDoubles/FakeRecentSearchRepository.swift)(저장 실패 흉내 옵션), [TestClock.swift](../../GithubSearchTests/TestDoubles/TestClock.swift)(시각 주입)
  - 계약 선언 3개와 `DefaultRecentSearchUseCase` 껍데기(`// TODO(구현):`)를 만들었다.
- **동시성 격리**
  - AI는 처음에 계획 7절을 근거로 테스트 더블에 `@MainActor`를 붙였다.
  - 질문을 받고, 붙이지 않아도 빌드되는지 직접 시험했다. 결과는 빌드 성공, 경고 없음이었다.
  - 이어서 `SWIFT_DEFAULT_ACTOR_ISOLATION`이 적용되는 범위(이 모듈에서 격리를 표시하지 않은 선언만 해당)를 설명했다.
  - 결정이 난 뒤에는 Domain 선언에 `nonisolated`를 붙이고 테스트의 `@MainActor`를 뺐다. 계획 7절 수정 문구는 제안만 했다.
- **Repository 구현체**
  - 2단계 범위라고 알린 뒤 껍데기를 만들었다가, 요청에 따라 지웠다.
- **구현 검토**
  - 컴파일 오류의 원인은 `prefix(10)`이 `ArraySlice`를 돌려준다는 점이었다.
  - 계획 4절(앱 실행 중 기준은 UseCase가 가진 목록)과 저장 실패 테스트의 관계를 설명했다.
  - 실패 11개와 7개를 원인별로 나눠 설명했다: 표기를 소문자로 바꿈, 중복 교체 없음, 10개 제한, 대소문자 무시 비교.
- **구현 수정**
  - 요청을 받아 AI가 [DefaultRecentSearchUseCase.swift](../../GithubSearch/Domain/UseCases/DefaultRecentSearchUseCase.swift)를 일부 고쳤다.
  - 정렬과 10개 제한은 init에서 한 번 하고, 대소문자 무시 비교는 `isSame` 하나로 모았다.
- **평가** (`implementation-reviewer` 2회)
  - 두 번 모두 "통과"였다.
  - 2차에서는, 1차 참고 사항(자동완성 입력 공백)을 반영한 코드가 입력이 아니라 저장된 검색어 쪽 공백을 지운다는 점을 🟡로 지적했다.
- **공백 처리 위치**
  - 선택지: (가) UseCase에서 공백 제거, (나) ViewModel에서 공백 제거
  - AI는 `add`와 맞춘다는 이유로 (가)를 추천했다. 바로 앞에서는 ViewModel 쪽을 권했던 것을 고친 것이다.
  - (가)로 정한 뒤 테스트 2개를 추가하고, 계획 4절·8절과 프로토콜 주석을 고쳤다.
- **시뮬레이터 오류 분석**
  - `No matching device`의 원인은 세션 테스트와 Xcode 테스트가 같은 복제 시뮬레이터(`XCTestDevices`)를 함께 쓴 것으로 봤다.
- **마무리**
  - 커밋 계획(docs → test → feat → 완료 표시)을 제안했다.
  - 계획 10절의 1단계를 "완료"로 바꿨다.
  - [search-screen-ac.md](../plans/search-screen-ac.md)에 `상태` 열(완료 / 1단계 완료 / 대기)을 추가했다.

## 내 판단


| 항목                                 | AI 제안                                    | 결정                                                                                      | 이유                                                                                         |
| ---------------------------------- | ---------------------------------------- | --------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------ |
| 파일 머리 주석                           | AI가 만든 파일에 머리 주석 없음                      | 수정: Xcode 템플릿 형식 머리 주석 추가                                                               | 파일 형식 통일                                                                                   |
| Domain·Data 동시성 격리                 | 계획 7절대로 MainActor(테스트 더블에도 `@MainActor`) | 수정: Domain·Data는 `nonisolated`, Presentation·App만 MainActor. 계획 7절을 직접 고쳐 커밋(`935db86`) | "실제 UI 관련 로직이 아닌 경우 @MainActor로 선언할 이유는 없어보입니다". 계획에는 "Domain은 실행 맥락(UI 액터)에 의존하지 않는다"로 적음 |
| Repository 구현체 껍데기                 | 2단계 범위라고 알리며 생성                          | 거절: 제거                                                                                  | 2단계 범위라는 안내를 듣고 1단계에 넣지 않음                                                                 |
| 실행 중 목록 기준                         | 호출마다 `load()`하지 말고 init에서 불러온 목록을 들고 있기  | 수용: 직접 구현                                                                               | 계획 4절과 저장 실패 테스트에 맞추기 위해                                                                   |
| `DefaultRecentSearchUseCase` 최종 구현 | 실패 원인 분석                                 | 수정을 AI에게 요청하고 결과 수용                                                                     | 직접 작성한 코드에서 실패 케이스 해결을 위한 논의 및 적용                                                          |
| 자동완성 입력 공백 처리 위치                   | (가) UseCase 추천                           | 수용: (가)                                                                                 | 해결 위치 제안 및 확인                                                                              |
| 공백 처리 1차 반영                        | (평가 참고 사항)                               | 저장된 검색어를 trim했다가, AI와 평가가 지적해 입력을 trim하도록 직접 수정                                         | 지적 내용 확인                                                                                   |
| 테스트 실행 주체                          | AI가 세션에서 `xcodebuild test` 실행            | 수정: 테스트 실행은 직접 함                                                                        | "세션에서 실행하는 테스트와 꼬이면 제가 실행하면 계속 실패하고 있어서"                                                   |
| 커밋 분리                              | docs → test → feat → 완료 표시, 4개           | 수용: 1\~3 따로, 4는 계획·AC 완료 표시를 묶어 커밋                                                      | 이력에 "테스트 먼저" 순서를 남김                                                                        |
| AC 표 완료 표시                         | `상태` 열 추가(완료 / 1단계 완료 / 대기)              | 수용                                                                                      | 단순 표 업데이트                                                                                  |


## 검증

- **테스트 작성 직후**
  - AI가 세션에서 iOS 26.0 iPhone 17 Pro로 실행했다. 27개 모두 실패했고, 템플릿 테스트만 통과했다. 빌드 경고는 0건이었다.
- **최종 구현**
  - Xcode에서 직접 실행해 전부 통과를 확인했다(30개 = Domain 29 + 템플릿 1).
- **독립 평가**
  - `implementation-reviewer`가 2회 직접 빌드·테스트했고, 두 번 모두 통과였다.
  - 확인 기준(Domain 테스트 통과, 경고 없음, 3절 점검)과 1단계 AC 15행이 모두 충족됐다.
- **새 테스트 2개의 실패 확인**
  - 구현을 먼저 고쳐서 "테스트 먼저 실패 확인" 순서를 지키지 못했다.
  - 대신 AI가 이전 구현으로 잠시 되돌려, 2개가 실패하는 것을 확인했다.
- **AI가 틀렸거나 바로잡힌 것**
  - 테스트 더블의 `@MainActor`를 계획 문장만으로 설명했다. 실제로는 빼도 빌드됐다.
  - 세션 테스트 실행이 Xcode 실행과 겹쳐 시뮬레이터 오류(`No matching device`, `Invalid connectionUUID`)가 났다.
  - 실패 확인을 위해 구현 파일을 미리 알리지 않고 1~2분 동안 이전 구현으로 바꿨다. 그사이 Xcode에서 실행한 테스트가 실패했을 가능성이 있다. 다시 실행하니 전부 통과했다.
  - 공백 처리 위치를 처음에는 ViewModel 쪽으로 권했다가 (가) UseCase로 바꿔 추천했다.
- **사람 확인 AC**: 1단계에는 없다. 4단계에서 확인한다.
- **iOS 17.2 시뮬레이터 테스트**: 미확인. 계획상 4단계에서 확인한다.