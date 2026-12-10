//
//  SearchResultViewModel.swift
//  GithubSearch
//
//  Created by 김기현 on 12/10/26.
//

import Combine
import Foundation

/// 제출 한 번에 하나가 만들어지고, 결과 영역을 떠나면(새 제출, 결과 모드 이탈) 버려진다 (계획 6절)
@MainActor
final class SearchResultViewModel: ObservableObject {
    struct State: Equatable {
        var phase: SearchResultPhase = .loading       // P0
        var items: [GitHubRepo] = []
        var totalCount: Int = 0
        var nextPageState: NextPageState = .idle
    }

    enum Action {
        case onAppear                    // 결과 영역 표시
        case itemAppeared(GitHubRepo)    // 항목이 화면에 나타남
        case retry                       // 첫 페이지 다시 시도
        case retryNextPage               // 다음 페이지 다시 시도
    }

    private let keyword: String
    private let useCase: SearchRepositoriesUseCase
    /// 1페이지 자동 요청은 ViewModel당 한 번
    private var hasStarted = false
    /// 다음에 요청할 페이지
    private var nextPage = 1
    /// 요청에 성공한 페이지 수
    private var successfulPageCount = 0

    @Published private(set) var state = State()

    /// 진행 중인(또는 마지막으로 시작한) 요청 작업. 요청을 시작하는 `send` 안에서 바로 설정한다.
    /// 테스트는 이 작업이 끝날 때까지 기다린 뒤 상태를 검사한다
    private(set) var task: Task<Void, Never>? {
        didSet {
            // 방어 코드: 지금 가드 구조에서는 요청이 겹치지 않지만, 새 작업이 이전 작업을 대신하면 이전 작업은 취소한다.
            // P8a 자동 요청은 실행 중인 작업 안에서 새 작업을 담으므로 그 작업 자신이 취소된다.
            // 따라서 `loadNextPage()`를 부른 뒤에는 그 작업에서 `Task.isCancelled`에 기대는 코드를 두지 않는다
            oldValue?.cancel()
        }
    }
    
    /// "{n}개 저장소", 지역 설정과 무관한 천 단위 쉼표 (P13)
    var totalCountText: String {
        state.totalCount.formatted(.commaSeparated) + "개 저장소"
    }

    init(keyword: String, useCase: SearchRepositoriesUseCase) {
        self.keyword = keyword
        self.useCase = useCase
    }

    /// ViewModel이 버려지면 진행 중인 요청을 취소한다
    deinit {
        task?.cancel()
    }

    func send(_ action: Action) {
        reduce(action)
    }
    
    private func reduce(_ action: Action) {
        switch action {
        case .onAppear:
            // 다시 돌아온 경우 요청하지 않고 상태를 유지한다
            guard !hasStarted else { return }
            hasStarted = true
            loadFirstPage()

        case .itemAppeared(let repo):
            // 첫 페이지 전, 실패 시 무시 / 요청 중, 종료, 실패 시 무시
            guard state.phase == .loaded, state.nextPageState == .idle else { return }
            // 끝에서 10번째 이내 항목
            guard let index = state.items.firstIndex(where: { $0.id == repo.id }),
                  index >= state.items.count - 10 else { return }
            loadNextPage()

        case .retry:
            // 첫 페이지 실패 상태에서만 동작
            guard case .failed = state.phase else { return }
            loadFirstPage()

        case .retryNextPage:
            // 다음 페이지 실패 상태에서만 동작
            guard case .failed = state.nextPageState else { return }
            loadNextPage()
        }
    }

    // MARK: - 첫 페이지

    private func loadFirstPage() {
        state.phase = .loading
        request(.first, page: 1)
    }

    private func applyFirstPage(_ result: Result<GitHubRepoPage, SearchError>) {
        switch result {
        case .success(let page):
            successfulPageCount = 1
            nextPage = 2

            var newState = state
            newState.totalCount = page.totalCount
            newState.items = Self.uniqueItems(page.items, excluding: [])
            if page.totalCount == 0 || newState.items.isEmpty {
                newState.phase = .empty
                newState.nextPageState = .exhausted
            } else {
                newState.phase = .loaded
                newState.nextPageState = hasReachedLimit(totalCount: page.totalCount) ? .exhausted : .idle
            }
            state = newState

        case .failure(let error):
            var newState = state
            newState.phase = .failed(error)
            newState.items = []
            state = newState
        }
    }

    // MARK: - 다음 페이지

    private func loadNextPage() {
        state.nextPageState = .loading
        request(.next, page: nextPage)
    }

    private func applyNextPage(_ result: Result<GitHubRepoPage, SearchError>) {
        switch result {
        case .success(let page):
            successfulPageCount += 1
            nextPage += 1

            // 이미 있는 id는 붙이지 않고, totalCount는 가장 최근 응답 값
            var newState = state
            let newItems = Self.uniqueItems(page.items, excluding: Set(newState.items.map(\.id)))
            newState.items.append(contentsOf: newItems)
            newState.totalCount = page.totalCount

            if page.items.isEmpty || hasReachedLimit(totalCount: page.totalCount) {
                // 받은 페이지가 비었거나 상한에 닿음
                newState.nextPageState = .exhausted
                state = newState
            } else if newItems.isEmpty {
                // 모두 중복이면 항목 표시를 기다리지 않고 바로 다음 페이지를 요청한다
                state = newState
                loadNextPage()
            } else {
                newState.nextPageState = .idle
                state = newState
            }

        case .failure(let error):
            // 목록은 그대로 두고 같은 페이지를 다시 시도할 수 있게 한다
            state.nextPageState = .failed(error)
        }
    }

    // MARK: - 공통

    /// 요청 종류. 응답을 어느 쪽으로 반영할지 정한다
    private enum PageKind {
        case first
        case next
    }

    /// 요청 작업을 시작해 `task`에 담는다.
    /// 작업은 응답을 기다리는 동안 ViewModel을 붙잡지 않는다. 그래야 ViewModel이 버려질 때 `deinit`이 불려 요청이 취소된다
    private func request(_ kind: PageKind, page: Int) {
        task = Task { [weak self, useCase, keyword] in
            let result: Result<GitHubRepoPage, SearchError>
            do {
                result = .success(try await useCase.execute(keyword: keyword, page: page))
            } catch is CancellationError {
                return
            } catch let error as SearchError {
                result = .failure(error)
            } catch {
                // 방어 코드: UseCase 계약(계획 4절)상 SearchError와 취소 외의 오류는 오지 않는다.
                // 만약 오면 원인을 알 수 없는 응답 오류로 보고 "결과를 불러오지 못함" 문구가 나오는 .decoding으로 표시한다
                result = .failure(.decoding)
            }
            // 취소된 작업의 결과는 (먼저 도착한 SearchError라도) 반영하지 않는다
            guard !Task.isCancelled, let self else { return }
            switch kind {
            case .first: applyFirstPage(result)
            case .next: applyNextPage(result)
            }
        }
    }

    /// 요청에 성공한 페이지 수 × 페이지 크기가 min(totalCount, 최대 결과 수) 이상인지
    private func hasReachedLimit(totalCount: Int) -> Bool {
        successfulPageCount * SearchPolicy.pageSize >= min(totalCount, SearchPolicy.maxResults)
    }

    /// `excluding`과 페이지 안에서 겹치는 id를 뺀 항목 (순서 유지)
    private static func uniqueItems(_ items: [GitHubRepo], excluding existingIDs: Set<Int>) -> [GitHubRepo] {
        var seen = existingIDs
        return items.filter { seen.insert($0.id).inserted }
    }
}

// MARK: - FormatStyle
private extension FormatStyle where Self == IntegerFormatStyle<Int> {
    static var commaSeparated: IntegerFormatStyle<Int> {
        .number
            .grouping(.automatic)
            .locale(Locale(identifier: "en_US"))
    }
}
