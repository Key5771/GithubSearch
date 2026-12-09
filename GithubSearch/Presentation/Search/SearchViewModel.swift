//
//  SearchViewModel.swift
//  GithubSearch
//
//  Created by 김기현 on 12/8/26.
//

import Combine
import Foundation

@MainActor
final class SearchViewModel: ObservableObject {
    struct State {
        var query: String = ""                    // 검색창 텍스트
        var recentSearches: [RecentSearch] = []   // 최근 검색 모드 목록
        var suggestions: [RecentSearch] = []      // 자동완성 모드 목록
        var mode: SearchMode = .recent            // 화면 아래 영역 모드
    }

    enum Action {
        case onAppear
        case queryChanged(String)
        case submit
        case select(keyword: String)
        case delete(keyword: String)
        case deleteAll
        case cancel
    }

    private let useCase: RecentSearchUseCase
    private var submissionCount = 0   // 제출마다 다른 SearchSubmission.id를 만든다 (S10)

    @Published private(set) var state = State()

    init(useCase: RecentSearchUseCase) {
        self.useCase = useCase
    }

    func send(_ action: Action) {
        reduce(action)
    }

    private func reduce(_ action: Action) {
        switch action {
        case .onAppear:
            state.recentSearches = useCase.recentSearches()

        case .queryChanged(let query):
            guard query != state.query else { return }
            // 검색창 텍스트는 입력한 그대로 둔다. 공백 제거는 모드 판정과 제출에서만 한다 (S2, S3, S5, S9)
            var newState = state
            newState.query = query
            newState.suggestions = useCase.suggestions(for: query)
            newState.mode = trimmed(query).isEmpty ? .recent : .autocomplete
            state = newState

        case .submit:
            search(keyword: state.query)

        case .select(let keyword):
            search(keyword: keyword)

        case .delete(let keyword):
            useCase.delete(keyword: keyword)
            state.recentSearches = useCase.recentSearches()

        case .deleteAll:
            useCase.deleteAll()
            state.recentSearches = useCase.recentSearches()

        case .cancel:
            var newState = state
            newState.query = ""
            newState.mode = .recent
            state = newState
        }
    }

    /// 제출·선택 공통 처리. 공백 제거 후 비어 있으면 아무것도 하지 않는다 (S4, S5, S8, S10)
    private func search(keyword: String) {
        let keyword = trimmed(keyword)
        guard !keyword.isEmpty else { return }

        useCase.add(keyword: keyword)
        submissionCount += 1

        var newState = state
        newState.query = keyword
        newState.mode = .result(SearchSubmission(id: submissionCount, keyword: keyword))
        newState.recentSearches = useCase.recentSearches()
        state = newState
    }

    private func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
