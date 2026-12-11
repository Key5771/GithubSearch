//
//  AppAssembly.swift
//  GithubSearch
//
//  Created by 김기현 on 12/9/26.
//

import Foundation

/// 의존성 조립. ViewModel을 구성하는 데 필요한 구체 타입(Default UseCase, UserDefaults·GitHub Repository, API 클라이언트)은
/// 여기서만 만든다. `GithubSearchApp`이 앱 수명 동안 한 번 만든다 (계획 2절 의존성 조립, 6절 C6)
struct AppAssembly {
    let recentSearchUseCase: RecentSearchUseCase
    let searchRepositoriesUseCase: SearchRepositoriesUseCase

    init() {
        let recentSearchRepository = DefaultsRecentSearchRepository(userDefaults: .standard)
        recentSearchUseCase = DefaultRecentSearchUseCase(repository: recentSearchRepository, now: { Date() })

        // 네트워크 세션(`GitHubAPIClient`)과 UseCase는 앱 전체에서 하나를 공유한다
        let client = GitHubAPIClient(configuration: .default)
        let searchRepository = GitHubSearchRepository(client: client)
        searchRepositoriesUseCase = DefaultSearchRepositoriesUseCase(repository: searchRepository)
    }

    /// 앱의 Coordinator. 두 팩토리는 이 조립의 의존성으로 ViewModel을 만든다
    func makeAppCoordinator() -> AppCoordinator {
        AppCoordinator(
            searchViewModelFactory: DefaultSearchViewModelFactory(useCase: recentSearchUseCase),
            resultViewModelFactory: DefaultSearchResultViewModelFactory(useCase: searchRepositoriesUseCase)
        )
    }
}

/// `SearchViewModelFactory`의 앱 구현
private struct DefaultSearchViewModelFactory: SearchViewModelFactory {
    private let useCase: RecentSearchUseCase

    init(useCase: RecentSearchUseCase) {
        self.useCase = useCase
    }

    func makeSearchViewModel() -> SearchViewModel {
        SearchViewModel(useCase: useCase)
    }
}

/// `SearchResultViewModelFactory`의 앱 구현. 결과 ViewModel은 제출마다 새로 만든다
private struct DefaultSearchResultViewModelFactory: SearchResultViewModelFactory {
    private let useCase: SearchRepositoriesUseCase

    init(useCase: SearchRepositoriesUseCase) {
        self.useCase = useCase
    }

    func makeSearchResultViewModel(keyword: String) -> SearchResultViewModel {
        SearchResultViewModel(keyword: keyword, useCase: useCase)
    }
}
