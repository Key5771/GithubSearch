# CLAUDE.md

GitHub 저장소 검색 iOS 앱(SwiftUI)입니다. 프로젝트 설명은 [README.md](README.md)

## 기준 문서
- 구현 계획: [docs/plans/search-screen-plan.md](docs/plans/search-screen-plan.md)(검색 화면), [docs/plans/search-result-plan.md](docs/plans/search-result-plan.md)(검색 결과), [docs/plans/navigation-coordinator-plan.md](docs/plans/navigation-coordinator-plan.md)(화면 이동·의존성 전달 리팩토링)
- 인수조건: 같은 폴더의 `*-ac.md`
- 계획 문서가 코드와 이 파일보다 우선합니다. 계획과 다르게 만들어야 하면 멈추고 계획 수정을 제안합니다.
  - 사용자가 요청할 때만 계획 문서를 고칩니다.
  - 고칠 때는 해당 절과 함께 끝의 변경 이력에 한 줄(날짜, 내용, "사용자 결정" 여부)을 남깁니다.
- 계획에 없는 화면·기능·계약(프로토콜 요구사항, 모델 필드, 상태 케이스)·외부 의존을 추가하지 않습니다.

## 하지 않는 것
- **테스트 실행과 앱 실행은 사용자가 합니다.** `xcodebuild test`, `test-without-building`, `simctl boot`, 앱 실행을 하지 않습니다. 서브에이전트에게 일을 맡길 때도 같은 제한을 전달합니다.
- **`project.pbxproj`를 고치지 않습니다.** 빌드 설정, 패키지, 타깃 변경은 위치와 값을 안내해 사용자에게 요청합니다. 앱·테스트 타깃은 폴더 동기화라 파일 추가에는 프로젝트 파일 수정이 필요 없습니다.
- **커밋, 푸시, 브랜치 생성, PR 생성을 하지 않습니다.** 메시지와 본문은 제안만 합니다.

## 빌드 확인
AI가 실행하는 빌드는 이것 하나입니다. DerivedData는 임시 폴더를 씁니다.

```bash
xcodebuild build-for-testing -project GithubSearch.xcodeproj -scheme GithubSearch \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.0' \
  -derivedDataPath <임시 폴더>
```
- 확인 기준은 빌드 성공과 Swift 경고 0개입니다. 출력의 `appintentsmetadataprocessor ... Metadata extraction skipped`는 도구 안내라 경고로 세지 않습니다.
- 사용자 확인 기기는 iOS 26.0 iPhone 17 Pro와 iOS 17.2 iPhone 15 Pro입니다.

## 코드 규칙
- **구조:** MVVM + Clean. 의존 방향은 `App → Presentation → Domain ← Data`입니다(README "프로젝트 구조").
  - 구체 타입(Default UseCase, Repository, API 클라이언트)은 App에서만 만듭니다.
  - `import Alamofire`는 `Data/`에만, `import Kingfisher`는 `Presentation/`에만 둡니다.
  - 계층 점검 `grep`은 각 계획 문서 3절에 있습니다.
- **ViewModel:** `ObservableObject` + `@Published private(set) var state`, `send(_ action:)` 형태를 지킵니다. View는 `send`와 `state`만 씁니다.
- **동시성:** Swift 6 언어 모드이고, 앱 타깃의 기본 격리는 MainActor입니다(Approachable Concurrency 켬).
  - Domain·Data 타입에는 `nonisolated`를 붙입니다.
  - 경고를 덮는 `@preconcurrency`, `nonisolated(unsafe)`, `@unchecked Sendable`, `DispatchQueue.main.async`, `Task.detached`는 쓰지 않습니다. 경고가 나면 원인을 보고합니다.
- **최소 배포 버전 iOS 17.0:** 17.0보다 높은 OS에서만 되는 API는 쓰지 않습니다.
- **import 순서:** [.claude/rules/import-order.md](.claude/rules/import-order.md)를 따릅니다.
- **DTO 디코딩:** [.claude/rules/dto-decoding.md](.claude/rules/dto-decoding.md)를 따릅니다.
- **`flatMap`:** 쓰지 않습니다.
- **테스트**
  - Swift Testing으로 씁니다. 실제 네트워크와 기본 UserDefaults를 쓰지 않습니다.
  - 시간은 주입하고, `Task.sleep`으로 타이밍을 맞추지 않습니다.
  - 테스트 더블은 `GithubSearchTests/TestDoubles/`에 둡니다.

## 작업 흐름
단계마다 아래 순서로 진행합니다. 자세한 내용은 [docs/README.md](docs/README.md)를 봅니다.
1. `/step-tests N`: AI가 실패하는 테스트와 선언을 쓰고 멈춥니다.
2. 사용자가 구현합니다. 사용자가 특정 부분을 명시적으로 요청할 때만 AI가 구현합니다.
3. `implementation-reviewer`로 평가합니다.
4. 사람 확인이 끝나면 계획 10절과 AC 표의 상태를 "완료"로 바꿉니다.
5. 커밋, PR, `/prompt-log` 순서로 진행합니다.

- **사용자 코드:** 사용자가 작성 중인 코드를 덮어쓰지 않습니다. 고치기 전에 파일을 다시 읽습니다.
- **커밋 메시지:** `feat:`, `fix:`, `test:`, `docs:` 접두사에 한국어 요약을 씁니다. 끝에는 `Co-Authored-By` 줄을 붙입니다.
- **PR 본문:** 끝에 `🤖 Generated with [Claude Code](https://claude.com/claude-code)`를 붙입니다. 테스트 개수 같은 숫자는 사용자가 확인한 값만 씁니다.

## AI 활용 기록 (`/prompt-log`)
- 기록은 `docs/prompts/NN-<slug>.md`에 저장하고, `docs/README.md`의 기록 목록 표에 한 줄을 추가합니다.
- 실명은 `[이름]`, 로컬 계정 경로는 `[계정]`으로 가리고, 이메일과 토큰은 쓰지 않습니다.
- 사용자 메시지 끝에 `- 프롬프트 제외`가 붙어 있으면 그 원문은 기록에 싣지 않습니다. 그래도 누가(AI·사용자) 작업했는지는 사실대로 남깁니다.
- AI가 틀렸다가 바로잡힌 내용은 숨기지 않고 기록합니다.
