# AI 활용 기록

과제 요건에 따라 AI Assist를 활용한 내용(프롬프트)을 남긴다.
각 기록은 **목적 → 프롬프트 → AI 결과 요약 → 내 판단 → 검증** 순서로 쓰며,
AI 결과를 어떻게 검토하고 무엇을 직접 결정했는지를 중심으로 정리한다.

**역할 분담**: 계획·인수조건·테스트·검토는 AI를 활용하고, 결정과 핵심 구현은 직접 한다.

## 작업 흐름
단계마다 Claude Code 스킬로 같은 형식을 유지한다.

1. [`/make-plan`](../.claude/skills/make-plan/SKILL.md): 요구사항에서 구현 계획 문서를 만들어 `docs/plans/`에 저장 (한 번)
   → [`plan-reviewer`](../.claude/agents/plan-reviewer.md) 서브에이전트가 요구사항 원문과 대조해 독립 평가
2. [`gwt-ac`](../.claude/skills/gwt-ac/SKILL.md): 승인된 계획 문서별로 Given-When-Then 인수조건 표를 만들어 `docs/plans/<계획 이름>-ac.md`에 저장 (한 번)
   → `확인 필요` 항목을 해결한 뒤 구현 시작
3. [`/step-tests N`](../.claude/skills/step-tests/SKILL.md): AI가 N단계의 AC로 **실패하는 테스트**를 작성하고 멈춤 (테스트가 컴파일되도록 계획의 계약만 선언)
   → **구현은 직접**: 테스트를 검토하고, 통과하도록 코드를 작성
   → [`implementation-reviewer`](../.claude/agents/implementation-reviewer.md) 서브에이전트가 직접 빌드·테스트하며 AC별로 독립 평가
   → `사람` AC 행을 시뮬레이터에서 확인하고 계획 문서의 단계 상태를 "완료"로 변경
4. 커밋 → PR
5. [`/prompt-log`](../.claude/skills/prompt-log/SKILL.md): AI 활용 기록을 `docs/prompts/`에 저장

3~5를 단계마다 반복한다.

## 기록 목록
| # | 단계 | 파일 |
|---|---|---|
| 01 | 구현 계획 문서와 인수조건 작성 | [01-plan-and-acceptance-criteria.md](prompts/01-plan-and-acceptance-criteria.md) |
| 02 | 검색 화면 1단계: 최근 검색어 Domain | [02-step1-recent-search-domain.md](prompts/02-step1-recent-search-domain.md) |
| 03 | 검색 화면 2단계: 최근 검색어 Data | [03-step2-recent-search-data.md](prompts/03-step2-recent-search-data.md) |
| 04 | 검색 화면 3단계: Presentation (ViewModel·날짜 표시) | [04-step3-search-presentation.md](prompts/04-step3-search-presentation.md) |
| 05 | 검색 화면 4단계: View·App 조립·템플릿 정리 | [05-step4-search-view-assembly.md](prompts/05-step4-search-view-assembly.md) |
| 06 | 검색 결과 1단계: Alamofire·Kingfisher 패키지 추가 | [06-result-step1-add-packages.md](prompts/06-result-step1-add-packages.md) |
| 07 | 검색 결과 2단계: Domain 계약·UseCase | [07-result-step2-domain.md](prompts/07-result-step2-domain.md) |
| 08 | 검색 결과 3단계: Data (GitHub API 클라이언트·DTO·Repository) | [08-result-step3-data.md](prompts/08-result-step3-data.md) |
| 09 | 검색 결과 4단계: Presentation (ViewModel·오류 문구) | [09-result-step4-presentation.md](prompts/09-result-step4-presentation.md) |
| 10 | 검색 결과 5단계: 결과 화면 View·저장소 웹 화면·App 조립 | [10-result-step5-view-webview.md](prompts/10-result-step5-view-webview.md) |
| 11 | 화면 이동·의존성 전달 구조 리팩토링 (Coordinator) | [11-navigation-coordinator.md](prompts/11-navigation-coordinator.md) |
| 12 | 검색 결과 스크롤·검색어 선택 시 키보드 내림 | [12-dismiss-keyboard.md](prompts/12-dismiss-keyboard.md) |
