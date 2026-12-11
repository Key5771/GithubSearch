//
//  AppAssembly.swift
//  GithubSearch
//
//  Created by 김기현 on 12/9/26.
//

import Foundation

/// 의존성 조립. 구체 타입(Default UseCase, UserDefaults·GitHub Repository, API 클라이언트)은 여기서만 만든다 (계획 2절, 3절)
enum AppAssembly {
    static func makeSearchViewModel() -> SearchViewModel {
        let repository = DefaultsRecentSearchRepository(userDefaults: .standard)
        let useCase = DefaultRecentSearchUseCase(repository: repository, now: { Date() })
        return SearchViewModel(useCase: useCase)
    }

    /// 결과 ViewModel 팩토리. 네트워크 세션(`GitHubAPIClient`)과 UseCase는 앱 전체에서 하나를 공유하고,
    /// 결과 ViewModel은 제출마다 새로 만든다
    static func makeSearchResultViewModelFactory() -> SearchResultViewModelFactory {
        let client = GitHubAPIClient(configuration: .default)
        let repository = GitHubSearchRepository(client: client)
        let useCase = DefaultSearchRepositoriesUseCase(repository: repository)
        return DefaultSearchResultViewModelFactory(useCase: useCase)
    }
}

/// `SearchResultViewModelFactory`의 앱 구현
private struct DefaultSearchResultViewModelFactory: SearchResultViewModelFactory {
    private let useCase: SearchRepositoriesUseCase

    init(useCase: SearchRepositoriesUseCase) {
        self.useCase = useCase
    }

    func makeSearchResultViewModel(keyword: String) -> SearchResultViewModel {
        SearchResultViewModel(keyword: keyword, useCase: useCase)
    }
}
