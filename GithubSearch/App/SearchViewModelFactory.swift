//
//  SearchViewModelFactory.swift
//  GithubSearch
//
//  Created by 김기현 on 12/11/26.
//

import Foundation

/// 검색 ViewModel을 만드는 수단. `AppCoordinator`가 생성될 때 한 번 쓴다 (계획 2절, 6절 C0)
protocol SearchViewModelFactory {
    func makeSearchViewModel() -> SearchViewModel
}
