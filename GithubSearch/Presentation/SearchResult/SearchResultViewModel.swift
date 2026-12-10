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

    let keyword: String
    private let useCase: SearchRepositoriesUseCase

    @Published private(set) var state = State()

    /// 진행 중인(또는 마지막으로 시작한) 요청 작업. 요청을 시작하는 `send` 안에서 바로 설정한다.
    /// 테스트는 이 작업이 끝날 때까지 기다린 뒤 상태를 검사한다
    private(set) var task: Task<Void, Never>?   // TODO(구현): 요청 작업을 담는다

    /// "{n}개 저장소", 지역 설정과 무관한 천 단위 쉼표 (P13)
    var totalCountText: String {
        // TODO(구현): P13
        ""
    }

    init(keyword: String, useCase: SearchRepositoriesUseCase) {
        self.keyword = keyword
        self.useCase = useCase
    }

    func send(_ action: Action) {
        // TODO(구현): P1~P11
    }
}
