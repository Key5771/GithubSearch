//
//  AppAssembly.swift
//  GithubSearch
//
//  Created by 김기현 on 12/9/26.
//

import Foundation

/// 의존성 조립. 구체 타입(Default UseCase, UserDefaults Repository)은 여기서만 만든다 (계획 2절, 3절)
enum AppAssembly {
    static func makeSearchViewModel() -> SearchViewModel {
        let repository = DefaultsRecentSearchRepository(userDefaults: .standard)
        let useCase = DefaultRecentSearchUseCase(repository: repository, now: { Date() })
        return SearchViewModel(useCase: useCase)
    }
}
