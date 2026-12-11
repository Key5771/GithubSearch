//
//  FakeSearchViewModelFactory.swift
//  GithubSearchTests
//
//  Created by 김기현 on 12/11/26.
//

import Foundation

@testable import GithubSearch

/// SearchViewModelFactory 대체. 기존 RecentSearchUseCase Fake로 검색 ViewModel을 만들고 호출 횟수와 만든 객체를 기록한다
@MainActor
final class FakeSearchViewModelFactory: SearchViewModelFactory {
    private(set) var makeCallCount = 0
    private(set) var madeViewModels: [SearchViewModel] = []
    private let useCase: FakeRecentSearchUseCase

    init(useCase: FakeRecentSearchUseCase = FakeRecentSearchUseCase()) {
        self.useCase = useCase
    }

    func makeSearchViewModel() -> SearchViewModel {
        makeCallCount += 1
        let viewModel = SearchViewModel(useCase: useCase)
        madeViewModels.append(viewModel)
        return viewModel
    }
}
