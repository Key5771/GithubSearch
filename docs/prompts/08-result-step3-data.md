# 08. 검색 결과 3단계: Data (GitHub API 클라이언트·DTO·Repository)

- 날짜: 2026-12-09 ~ 2026-12-10
- 도구: Claude Code (Claude Opus 5.5), 스킬 `/step-tests`, `/prompt-log`, 서브에이전트 `implementation-reviewer`
- 관련 이슈·PR: [#21](https://github.com/Key5771/GithubSearch/issues/21), [#22](https://github.com/Key5771/GithubSearch/pull/22)
## 목적

[search-result-plan.md](../plans/search-result-plan.md) 10절 3단계를 진행했다. 범위는 GitHub 저장소 검색 API를 호출하는 Data 계층이다.
AI에게 계획 8절 Data 테스트와 HTTP 응답 대체용 테스트 더블을 쓰게 했다. 구현 중에는 코드 검토와 일부 수정을, 끝난 뒤에는 독립 평가를 AI에게 맡겼다.

## 프롬프트

테스트 작성과 구조 변경:

> /step-tests 3  
> 현재 구현은 Repository에서 API를 바로 호출하도록 되어 있는데 API는 별도로 분리된 파일에서 관리하려고 합니다.  
> 그렇게 진행해주세요. 계획 문서도 수정해주세요.  
> GithubAPI 파일은 생성되지 않은 것으로 보입니다.  
> 테스트 코드 확인했습니다. 현재 변경 사항을 먼저 커밋 진행하려고 합니다. 커밋 계획 알려주세요.

구현 검토:

> githubapi의 구현을 확인해주세요.  
> DTO 정의를 추가해주세요.  
> GitHubAPIClient 구현 확인해주세요  
> GitHubAPIClient 구현 다시 확인해주세요  
> flatmap 은 사용하지 않는 방향으로 makeRepo를 수정해주세요. 그리고 static 메소드가 아닌 방향으로 수정했습니다.

평가와 지적 반영:

> 테스트 통과 확인. 3단계 구현 확인해주세요.  
> 모두 수용합니다. 적절한 리뷰로 확인했습니다.  
> 구현 수정 완료했습니다. 3단계 다시 리뷰  
> 1번 반영했습니다.  
> 2번 적용했고 3번 적용해주세요.  
> 테스트 통과 확인. 3단계 다시 리뷰

마무리:

> 커밋 계획을 알려주세요.  
> search-result-plan.md 3단계 완료 처리해주세요.  
> search-result-ac.md에도 반영이 필요할 것 같습니다.  
> pr 초안 알려주세요.  
> /prompt-log 3

## AI 결과 요약

- **테스트 작성** (`/step-tests 3`)
  - 테스트: [GitHubSearchRepositoryTests.swift](../../GithubSearchTests/Data/GitHubSearchRepositoryTests.swift). 처음에는 함수 10개였다.
    - 요청 형태(GET, `q`·`page`뿐)와 공백·`+`·한글 인코딩
    - 응답 매핑, avatar `nil`, html_url 항목 제외
    - 오류 매핑, 취소 전파
  - 테스트 더블: [StubURLProtocol.swift](../../GithubSearchTests/TestDoubles/StubURLProtocol.swift)
    - `URLSessionConfiguration.protocolClasses`로 HTTP 응답을 대체한다. 테스트 타깃은 Alamofire를 import하지 않는다.
    - 정적 상태는 `OSAllocatedUnfairLock`으로 보호하고, 스위트는 `.serialized`로 실행한다.
    - 취소 테스트는 `Task.sleep` 없이, 요청 도착과 작업 종료 중 먼저 오는 쪽을 기다리게 짰다.
  - 처음 생성자는 `GitHubSearchRepository.init(configuration:)`이었다.
- **API 분리**
  - 사용자 요청에 따라 구조를 `Data/Network/GitHubAPI`(엔드포인트)와 `GitHubAPIClient`(요청 실행·오류 매핑)로 나누자고 제안했다. Repository는 `init(client:)`로 클라이언트를 받는다.
  - 클라이언트 생성자를 Foundation 타입만 받게 해서, 테스트는 생성 코드 한 줄만 바꾸면 된다고 설명했다.
  - 승인을 받은 뒤 껍데기(`GitHubAPIClient`, Repository 생성자)와 테스트 도우미를 고쳤다.
  - 계획 3·4·7·8·10절과 변경 이력을 고쳤다.
  - 사용자 지적을 받고 빠뜨렸던 `GitHubAPI` 껍데기를 추가했다.
- **구현 검토** (사용자가 처음 구현한 코드)
  - `GitHubAPI`
    - 🔴 검색어를 문자열에 그대로 넣어 `+`·`&`·`#`이 인코딩되지 않는다.
    - 그 밖에 이름 겹침, 실패를 `nil`로 돌려줌, 남은 TODO를 지적했다.
    - Alamofire `URLRequestConvertible`과 `URLEncoding`을 쓰는 예시를 제시했다.
  - DTO (사용자 요청으로 AI가 작성): [SearchRepositoriesResponseDTO.swift](../../GithubSearch/Data/DTOs/SearchRepositoriesResponseDTO.swift)
    - `.claude/rules/dto-decoding.md`에 따라 URL은 `String?`으로 받았다.
  - `GitHubAPIClient` 1차: 몸체가 비어 있는 상태였다. `Session` 저장, `Sendable` 제약, 오류 매핑 순서를 안내했다.
  - `GitHubAPIClient` 2차: 지적한 것과 예시는 다음과 같다.
    - 빌드 오류(`Int?`)
    - 오류 매핑 누락 4가지: 취소, 디코딩, 네트워크, 2xx 확인
    - 요청 생성 오류가 매핑 밖에 있음
    - `mapError` 예시를 제시했다.
- **리뷰 지적 반영 수정 (AI가 함)**
  - [GitHubAPI.swift](../../GithubSearch/Data/Network/GitHubAPI.swift): `URLRequestConvertible` 채택, TODO 정리
  - [GitHubAPIClient.swift](../../GithubSearch/Data/Network/GitHubAPIClient.swift)
    - `session.request(endpoint)`로 엔드포인트를 그대로 넘긴다.
    - `mapError`를 취소 → 상태 코드 → 디코딩 → 네트워크 순서로 고쳤다.
  - 처음 구현은 사용자가 했다.
- **Repository**: [GitHubSearchRepository.swift](../../GithubSearch/Data/Repositories/GitHubSearchRepository.swift)
  - AI가 client 사용과 DTO 매핑 예시 코드를 제시했고, 사용자가 이를 바탕으로 작성했다. 사용자는 `makeRepo`를 인스턴스 메서드로 바꿨다.
  - 사용자 요청으로 AI가 `makeRepo`에서 `flatMap`을 빼고 `guard let`·`if let`으로 고쳤다.
- **1차 평가**: 판정 "통과", 🟡 4건
  - 🟡 1: `.validate` 없음
  - 🟡 2: 작업 취소 없이 온 `URLError.cancelled`도 취소로 처리
  - 🟡 3: iOS 17 `URL(string:)`이 관대해 `"not a url"`·상대 주소가 통과
  - 🟡 4: 7절 "구현 단계에서 확인" 결과 미기록
  - 참고: 취소 테스트 시간 제한, `.decoding` 경계, 3절 트리
- **지적 반영 (사용자가 모두 수용)**
  - 테스트를 먼저 추가했다: avatar·html URL 경계 인자, 작업 취소 없는 `URLError.cancelled`, 결과 형태로 디코딩되는 본문에 2xx가 아닌 상태, `.decoding` 경계, `.timeLimit`
  - 계획 문서를 보완했다.
    - 4절: URL 판단 기준, 오류 매핑 보완
    - 7절: 확인 결과 기록
    - 8절 항목, 3절 트리, 변경 이력
  - 구현 방향을 안내했다.
- **2차 평가**: 판정 "수정 필요"
  - 구현 파일에 🟡 1~3이 반영되어 있지 않았다. 파일 수정 시각을 근거로 저장되지 않은 편집일 가능성을 알렸다.
- **이어진 반영**
  - 🟡 1(`.validate`)과 🟡 2(`Task.isCancelled` 분기)는 사용자가 구현하고 AI가 확인했다.
  - 🟡 3은 사용자 요청으로 AI가 구현했다. `webURL(from:)`은 http·https scheme(소문자로 비교)과 `host()`를 확인하고, html_url·avatar_url 모두에 쓴다. macOS 스크립트로 경계 입력을 확인했다.
- **3차 평가**: 판정 "통과", 🔴·🟡 없음
- **마무리**
  - 커밋 계획은 계획 → 테스트 → 구현 순서로 나누자고 제안했다.
  - 계획 10절의 3단계를 "완료"로 바꿨다.
  - 사용자 지적을 받고 AC 표에 상태 열을 새로 만들었다: 완료 2, 3단계 완료 6, 대기 22.
  - PR 본문 초안을 썼다.

## 내 판단

| 항목                 | AI 제안                                     | 결정                                                                                  | 이유                                      |
| ------------------ | ----------------------------------------- | ----------------------------------------------------------------------------------- | --------------------------------------- |
| API 호출 위치          | Repository가 직접 호출(`init(configuration:)`) | 수정: `Data/Network/`에 `GitHubAPI`·`GitHubAPIClient`로 분리, Repository는 `init(client:)` | "API는 별도로 분리된 파일에서 관리하려고 합니다"           |
| `GitHubAPI` 구현     | `URLRequestConvertible`, `URLEncoding` 예시 | 수용: 예시대로 구현                                                                         | 적절한 제안으로 판단                             |
| DTO 작성 주체          | (구현에 속하므로 사용자 몫으로 남김)                     | AI에게 작성 요청                                                                          | AI를 활용하여 간단 작업 지시                       |
| 1차 평가 🟡 4건과 참고 사항 | 테스트·계획·구현 보완                              | 수용: "모두 수용합니다. 적절한 리뷰로 확인했습니다."                                                     | 적절한 리뷰로 판단                              |
| 🟡 3 처리 방식         | (a) 코드·테스트 수정 또는 (b) 계획에 현재 동작 명시         | (a): 구현은 AI에게 요청                                                                    | 간단한 수정                                  |
| AC 표 상태            | "상태 열이 없어 갱신할 것 없음"                       | 수정: 상태 열 추가 요청                                                                      | "search-result-ac.md에도 반영이 필요할 것 같습니다." |

## 검증

- **빌드:** AI는 변경마다 `build-for-testing`만 실행했다. 최종 테스트 빌드는 성공했고 Swift 경고는 0건이었다.
  - 중간에 `#require`가 불필요하다는 경고 2건이 나와 AI가 고쳤다.
  - 사용자가 작업 중이던 상태에서 빌드 실패가 두 번 있었다(`GitHubAPI.searchRepositories`를 타입으로 씀, 빈 몸체). AI가 원인을 안내했다.
- **3절 점검:** 이 문서 6개와 짝 문서 3개, 모두 통과했다.
- **단위 테스트:** 사용자가 Xcode에서 Data 테스트 통과를 두 번 확인했다("테스트 통과 확인"). 최종 테스트는 함수 12개, 실행 27건이다. AI는 테스트를 실행하지 않았다.
- **실패 확인:** 새 테스트가 껍데기와 수정 전 구현에서 실패한다는 것은 AI가 코드를 읽고 판단했다. 사용자가 실패를 직접 확인했는지는 대화에 남지 않았다. (작성 필요)
- **독립 평가:** `implementation-reviewer`가 3회 평가했다. 1차 통과(🟡 4) → 2차 수정 필요 → 3차 통과. 모두 테스트 실행 없이 빌드와 코드 판단으로 평가했다.
- **AI가 틀렸거나 놓쳤다가 바로잡힌 것**
  - 테스트 수 안내가 틀렸다. AI는 처음 테스트를 17건이라 했지만 실제로는 16건이었고, 1차 평가 에이전트는 13개(18건)라고 했다. AI가 파일에서 직접 세어 정정했다.
  - AI는 iOS 17 `URL(string:)`이 관대하다는 점을 알고도 테스트 입력을 빈 문자열과 `null`로만 좁혔다. 계획의 "URL이 아니면" 규칙이 사실상 적용되지 않는다는 문제는 1차 평가가 🟡 3으로 찾았다.
  - AI는 API 분리 직후 `GitHubAPI` 파일을 만들지 않았다. 사용자 지적을 받고 추가했다.
  - AI는 AC 표에 상태 열이 없다는 이유로 갱신하지 않았다. 사용자 지적을 받고 짝 문서와 같은 방식으로 열을 추가했다.
- **2차 평가의 "수정 필요"**는 사용자의 구현 수정이 디스크에 반영되기 전 상태를 평가한 결과였다.
