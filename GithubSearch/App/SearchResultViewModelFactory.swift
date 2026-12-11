//
//  SearchResultViewModelFactory.swift
//  GithubSearch
//
//  Created by 김기현 on 12/10/26.
//

import Foundation

/// 검색어로 결과 ViewModel을 만드는 수단. `AppCoordinator`가 제출별로 쓴다 (계획 2절, 6절 C1)
protocol SearchResultViewModelFactory {
    func makeSearchResultViewModel(keyword: String) -> SearchResultViewModel
}
