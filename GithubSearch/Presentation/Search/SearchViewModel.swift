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

    @Published private(set) var state = State()

    init(useCase: RecentSearchUseCase) {
        self.useCase = useCase
    }

    func send(_ action: Action) {
        // TODO(구현): reduce(action)
    }

    private func reduce(_ action: Action) {
        switch action {
        case .onAppear:
            // TODO(구현): 저장된 최근 검색어를 불러온다 (S1)
            break
        case .queryChanged:
            // TODO(구현): query를 바꾸고 모드·자동완성 후보를 갱신한다 (S2, S3, S9)
            break
        case .submit:
            // TODO(구현): 공백 제거 후 비어 있으면 무시, 아니면 저장하고 결과 모드 (S4, S5, S10)
            break
        case .select:
            // TODO(구현): keyword로 query를 바꾸고 제출과 같이 처리 (S8)
            break
        case .delete:
            // TODO(구현): keyword를 삭제하고 목록 갱신 (S11, S13)
            break
        case .deleteAll:
            // TODO(구현): 모두 삭제하고 목록 갱신 (S12, S13)
            break
        case .cancel:
            // TODO(구현): query를 비우고 최근 검색 모드 (S14)
            break
        }
    }
}
