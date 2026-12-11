//
//  AppCoordinator.swift
//  GithubSearch
//
//  Created by 김기현 on 12/11/26.
//

import Combine
import Foundation
import SwiftUI

/// 두 화면의 Coordinator 구현. 화면 이동 경로와 ViewModel의 소유를 맡는다 (계획 2절, 4절, 6절)
final class AppCoordinator: ObservableObject, SearchCoordinator, SearchResultCoordinator {
    @Published var path: [AppRoute] = []
    let searchViewModel: SearchViewModel

    private let resultViewModelFactory: SearchResultViewModelFactory
    /// 현재 결과 모드 제출의 결과 ViewModel. 화면이 관찰하는 상태가 아니다 (계획 2절 상태 관리 형태)
    private var keptResult: (submission: SearchSubmission, viewModel: SearchResultViewModel)?
    private var modeSubscription: AnyCancellable?

    init(searchViewModelFactory: SearchViewModelFactory, resultViewModelFactory: SearchResultViewModelFactory) {
        // C0: 검색 ViewModel은 생성될 때 한 번 만든다
        self.searchViewModel = searchViewModelFactory.makeSearchViewModel()
        self.resultViewModelFactory = resultViewModelFactory

        // C2, C3: `@Published`는 값이 바뀌기 직전에 새 값을 동기로 전달하므로, 해제는 그 `send` 안에서 끝난다
        modeSubscription = searchViewModel.$state
            .map(\.mode)
            .sink { [weak self] mode in
                self?.releaseResult(ifNotIn: mode)
            }
    }

    /// 제출에 해당하는 결과 ViewModel. 결과 화면 제공과 테스트가 함께 쓴다
    func resultViewModel(for submission: SearchSubmission) -> SearchResultViewModel {
        // C1, C4: 보관 중인 제출이면 같은 객체
        if let keptResult, keptResult.submission == submission {
            return keptResult.viewModel
        }

        let viewModel = resultViewModelFactory.makeSearchResultViewModel(keyword: submission.keyword)
        // C1: 현재 결과 모드의 제출일 때만 보관한다
        if searchViewModel.state.mode == .result(submission) {
            keptResult = (submission, viewModel)
        }
        return viewModel
    }

    /// 1단계: 지금 형태의 `SearchResultView`에 결과 ViewModel 객체를 넘긴다 (계획 10절 1단계)
    func resultView(for submission: SearchSubmission) -> SearchResultView {
        SearchResultView(viewModel: self.resultViewModel(for: submission))
    }

    // C5
    func showRepository(_ repo: GitHubRepo) {
        path.append(.repoWeb(name: repo.name, url: repo.htmlURL))
    }

    /// 모드가 보관 중인 제출의 결과 모드가 아니면 보관하던 결과 ViewModel을 놓는다 (C2, C3)
    private func releaseResult(ifNotIn mode: SearchMode) {
        guard let keptResult, mode != .result(keptResult.submission) else { return }
        self.keptResult = nil
    }
}
