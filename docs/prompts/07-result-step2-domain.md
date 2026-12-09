# 07. 검색 결과 2단계: Domain 계약·UseCase

- 날짜: 2026-12-09
- 도구: Claude Code (Claude Opus 5.5), 스킬 `/step-tests`, `/prompt-log`, 서브에이전트 `implementation-reviewer`
- 관련 이슈·PR: (작성 필요: 이슈 번호, PR 번호)

## 목적

[search-result-plan.md](../plans/search-result-plan.md) 10절 2단계를 진행했다. 범위는 검색 결과 Domain 계약 선언과 `DefaultSearchRepositoriesUseCase`다.
AI에게 계획 4절 계약 선언, 계획 8절 Domain 테스트, 테스트 더블을 쓰게 했다. UseCase 구현은 직접 했고, 평가는 독립 에이전트에게 맡겼다.

## 프롬프트

> /step-tests 2  
> 테스트 검토 완료했습니다. 구현 전 커밋을 진행하려고 해요.  
> 구현 완료했습니다. 2단계 구현 평가해주세요.  
> search-result-plan.md 2단계 완료 처리해주세요.  
> PR 초안 알려주세요.  
> /prompt-log

## AI 결과 요약

- **시작 전 확인** (`/step-tests 2`)
  - 1단계 완료, 브랜치 `feature/search-result-domain`, 커밋하지 않은 변경 없음을 확인했다.
  - AC 표에 단계 열이 2인 행이 없어서, 계획 8절 Domain 3항목만 테스트로 옮긴다고 알렸다.
- **계약 선언** (계획 4절 그대로, 모두 `nonisolated`)
  - `Domain/Entities/`: [GitHubRepo](../../GithubSearch/Domain/Entities/GitHubRepo.swift), [GitHubRepoPage](../../GithubSearch/Domain/Entities/GitHubRepoPage.swift), [SearchError](../../GithubSearch/Domain/Entities/SearchError.swift), [SearchPolicy](../../GithubSearch/Domain/Entities/SearchPolicy.swift)
  - [SearchRepository](../../GithubSearch/Domain/Interfaces/SearchRepository.swift), [SearchRepositoriesUseCase](../../GithubSearch/Domain/UseCases/SearchRepositoriesUseCase.swift)
- **껍데기**
  - [DefaultSearchRepositoriesUseCase](../../GithubSearch/Domain/UseCases/DefaultSearchRepositoriesUseCase.swift): `init(repository:)`. 처음에는 빈 페이지를 돌려주는 몸체에 `// TODO(구현):`를 달았다.
- **테스트 더블**
  - [StubSearchRepository](../../GithubSearchTests/TestDoubles/StubSearchRepository.swift): 정해 둔 결과(성공 또는 오류)를 돌려주고, 받은 요청을 기록한다.
- **테스트**: [DefaultSearchRepositoriesUseCaseTests](../../GithubSearchTests/Domain/DefaultSearchRepositoriesUseCaseTests.swift) 3개, 실행 6건
  - 검색어·페이지를 그대로 넘기고 결과를 그대로 돌려준다. 가공이나 페이지 고정을 잡으려고 `"swift ui"`와 page 3을 썼다.
  - `SearchError` 4종을 그대로 다시 던진다(매개변수 테스트).
  - `CancellationError`를 `SearchError`로 바꾸지 않고 전파한다.
  - 처음에 쓴 테스트 도우미에 강제 언래핑(`!`)이 있어서, 보고 전에 `#require`로 바꿨다.
- **보고**
  - 계획에 없던 결정 두 가지를 알렸다: `SearchPolicy`를 `Domain/Entities/`에 둔 것, 생성자 `init(repository:)`.
- **커밋 계획**
  - 구현 전 커밋을 "계약 선언"과 "테스트 작성" 둘로 나누자고 제안했다.
- **평가** (`implementation-reviewer`): 판정 "통과", 🔴·🟡 없음
  - 계약이 4절과 같고, 구현은 위임 한 줄이며, 테스트는 구현 없이는 통과하지 않는다고 확인했다.
  - 참고: 계획 3절 디렉터리 트리의 `Entities` 목록에 `SearchPolicy`가 없다.
- **마무리**
  - 계획 10절의 2단계를 "완료"로 바꿨다.
  - PR 본문 초안을 썼다.

## 내 판단


| 항목                                 | AI 제안                          | 결정                              | 이유              |
| ---------------------------------- | ------------------------------ | ------------------------------- | --------------- |
| 테스트·계약 검토                          | 계획 8절 Domain 3항목 테스트, 4절 계약 선언 | 수용: 고치지 않고 커밋                   | 테스트 코드 문제 없음 확인 |
| 구현 전 커밋 나누기                        | "계약 선언"과 "테스트 작성" 두 커밋         | 수용: `e7958bd`, `5536026`        | 내용에 맞는 커밋으로 진행  |
| UseCase 구현                         | 구현 방향은 껍데기 TODO 주석에만 적음        | 직접 구현: Repository에 그대로 위임하는 한 줄 | 직접 구현           |
| 평가 참고 사항(3절 트리에 `SearchPolicy` 추가) | 계획 3절 트리 수정을 권장                | 이번 단계에서는 반영하지 않음                |                 |


## 검증

- **빌드:** AI는 `build-for-testing`만 실행했다. 테스트 빌드는 성공했고 경고는 0건이었다.
- **3절 점검:** 이 문서 6개와 짝 문서 3개, 모두 통과했다.
- **실패 확인**
  - 새 테스트가 껍데기 상태에서 실패하는지는 AI가 코드를 읽고 판단했다.
  - 사용자가 Xcode에서 실패를 확인했는지는 대화에 남지 않았다. (작성 필요)
- **테스트 통과**
  - 구현 뒤 Domain 테스트 통과는 사용자가 확인한 것으로 보고 PR 초안에 적었다.
  - 대화에 명시적인 실행 결과는 없다. (작성 필요)
- **독립 평가:** `implementation-reviewer`가 1회 평가해 "통과"로 판정했다. 테스트 실행 없이 빌드와 코드 판단으로 평가했다.
- **AI가 고친 것:** 테스트 도우미의 강제 언래핑을 AI가 보고 전에 스스로 `#require`로 바꿨다. 사용자에게 넘기기 전에 바로잡은 것이다.