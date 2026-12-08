# 03. 검색 화면 2단계: 최근 검색어 Data

- 날짜: 2026-12-08
- 도구: Claude Code (Claude Opus 5.5), 스킬 `/step-tests`, `/prompt-log`, 서브에이전트 `implementation-reviewer`
- 관련 이슈·PR: [#9](https://github.com/Key5771/GithubSearch/issues/9)

## 목적

[search-screen-plan.md](../plans/search-screen-plan.md) 10절 2단계(Data: UserDefaults 기반 `RecentSearchRepository` 구현)를 진행했다.
AI에게 인수조건(AC)과 계획 8절에 맞는 실패하는 테스트를 쓰게 하고, 구현 검토와 독립 평가에도 AI를 썼다.
1단계 PR 본문 초안도 AI에게 받았다.

## 프롬프트

1단계 PR 초안:

> PR 초안 알려주세요.

테스트 작성:

> /step-tests 2

이름 변경과 구현 검토:

> DefaultsRecentSearchRepository로 파일명 및 클래스명 변경  
> 계획 문서도 수정해주세요. 그리고 코드 확인해주세요.  
> 수정 진행해주세요.

평가와 마무리:

> 2단계 코드리뷰  
> 평가 결과 나오면 알려주세요  
> Xcode에서 테스트 실행했더니 전부 통과했습니다.  
> /prompt-log

## AI 결과 요약

- **테스트 작성** (`/step-tests 2`)
  - [DefaultsRecentSearchRepositoryTests.swift](../../GithubSearchTests/Data/DefaultsRecentSearchRepositoryTests.swift)에 7개를 썼다.
  - 계획 8절 Data 3개 항목과 AC1-10, 22, 23, 27을 옮겼다.
  - 테스트마다 UUID 이름의 UserDefaults suite를 만들고 `deinit`에서 지운다.
  - 빈 목록을 기대하는 테스트도 껍데기 상태에서는 실패하도록, Given을 `#require`로 먼저 확인했다.
  - 깨진 데이터 테스트는 저장 키 이름을 모르는 채로, 저장 전후에 새로 생긴 키를 찾아 값을 깨뜨린다. 계획 4절 "저장 형식은 Data 내부 결정"을 지키려고 이렇게 했다.
  - 날짜에 1초 미만 값을 넣어, S16의 "같은 날짜"를 정밀하게 검증한다.
  - 시작할 때 현재 브랜치가 `main`이라는 것을 알리고 `feature/recent-search-data`를 제안했다.
  - 1단계에서 정한 대로 테스트는 실행하지 않았다. `build-for-testing`으로 컴파일과 경고만 확인했다.
- **이름 변경**
  - 파일, 클래스, 테스트 스위트를 `DefaultsRecentSearchRepository`로 바꿨다.
  - 계획 3절 점검 grep 패턴(`UserDefaults[A-Za-z]*Repository(`)이 새 이름을 잡지 못한다는 점을 짚었다.
  - 요청에 따라 계획 4·7·8·10절의 이름과 3절 grep, D절 변경 이력을 고쳤다.
- **구현 검토**
  - 사용자 구현은 `setValue([RecentSearch], forKey:)`로 저장하고 `as? [RecentSearch]`로 읽었다.
  - AI는 property list가 아닌 값을 넣으면 런타임 예외(크래시)가 나고, `load`는 항상 빈 목록이라고 지적했다.
  - `setValue(_:forKey:)`(KVC) 대신 `set(_:forKey:)`를 쓰라고 했다.
  - 고치는 방향으로 Data 계층 안의 `Codable` 저장용 타입, JSON 인코딩, `nonisolated` 표기, 기본 날짜 형식 유지를 제안했다.
- **구현 수정**
  - 요청을 받아 AI가 [DefaultsRecentSearchRepository.swift](../../GithubSearch/Data/Persistence/DefaultsRecentSearchRepository.swift)를 일부 고쳤다.
  - `nonisolated private struct StoredRecentSearch`를 두고, JSON으로 인코딩·디코딩한다. 실패하면 `[]`를 돌려주거나 아무것도 하지 않는다.
  - 이후 사용자가 줄바꿈과 `map` 표기를 다듬었다.
- **평가** (`implementation-reviewer`)
  - 판정은 "통과"였다.
  - 시뮬레이터 테스트는 실행하지 않게 했다. 그래서 테스트 통과 여부는 코드를 읽고 판단했고, Foundation 스크립트로 일부 동작을 따로 확인했다.
  - 참고 사항: 저장 키 이름 `"RECENT_SEARCH_KEYWORD"`가 목록을 저장한다는 뜻을 담지 못한다. 출시 후에는 바꾸기 어렵다.
- **완료 표시**
  - 계획 10절의 2단계를 "완료"로 바꿨다.
  - AC 표 상태: AC1-27은 "완료", AC1-10, 22, 23은 "2단계 완료"

## 내 판단

| 항목            | AI 제안                                                         | 결정                                                          | 이유                                                  |
| ------------- | ------------------------------------------------------------- | ----------------------------------------------------------- | --------------------------------------------------- |
| Repository 이름 | 계획대로 `UserDefaultsRecentSearchRepository`                     | 수정: `DefaultsRecentSearchRepository`로 변경. 계획 문서 수정은 AI에게 요청 | UseCase와 네이밍 형태 통일                                  |
| 3절 점검 grep    | 새 이름에 맞게 패턴 변경                                                | 수용                                                          | 패턴을 그대로 두면 Presentation에서 새 이름으로 생성하는 코드를 잡지 못함     |
| 저장 형식 위치      | Domain `RecentSearch`에 `Codable`을 붙이지 않고, Data 안의 저장용 타입으로 처리 | 수용                                                          | Domain 데이터와 분리                                      |
| 테스트 실행        | AI·평가 에이전트는 실행하지 않고 빌드만 확인                                    | 수용: 테스트는 Xcode에서 직접 실행                                      | 1단계에서 세션 테스트와 Xcode 테스트가 겹쳐 시뮬레이터 오류가 났던 문제를 피하기 위해 |
| 저장 키 이름       | (평가 ⚪) 출시 전에 `recentSearches` 같은 이름으로 변경                      | 거절: `"RECENT_SEARCH_KEYWORD"` 유지                            | 변경으로 인한 이점 없음                                       |

## 검증

- **테스트 작성 직후**
  - AI가 `build-for-testing`만 실행했다. 테스트 빌드는 성공했고 경고는 0건이었다.
  - 새 테스트 7개가 실패하는지는 껍데기 코드를 읽고 판단했다.
  - 사용자 쪽 실행 결과는 대화에 남지 않았다. (작성 필요)
- **최종 구현**
  - 사용자가 Xcode에서 실행해 전부 통과를 확인했다(37개 = Data 7 + Domain 29 + 템플릿 1).
- **독립 평가**
  - `implementation-reviewer`의 판정은 "통과"였다. 별도 DerivedData로 빌드했고, 경고는 0건이었다.
  - 3절 점검, 7절 격리, 4절 오류 정책을 모두 충족했다.
  - 테스트는 실행하지 않고 코드를 읽어 판단했다.
  - Foundation 스크립트로 두 가지를 확인했다. JSON 기본 날짜 형식은 1초 미만 값을 손실 없이 왕복했다(2만 회). 문자열이 저장된 키를 `data(forKey:)`로 읽으면 `nil`이 나왔다.
- **AI 검토로 잡은 문제**
  - 첫 구현은 property list가 아닌 값을 UserDefaults에 넣는 코드였다. 실행 전에 코드만 보고 크래시를 짚었다.
  - 이름 변경 뒤 3절 점검 grep이 새 이름을 놓치는 문제도 짚었다.
- **사람 확인 AC**: AC1-10, 22, 23의 앱 재시작 확인은 4단계에서 한다(미확인).
