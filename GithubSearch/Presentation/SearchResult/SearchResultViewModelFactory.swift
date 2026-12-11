//
//  SearchResultViewModelFactory.swift
//  GithubSearch
//
//  Created by 김기현 on 12/10/26.
//

import Foundation

/// 검색어로 결과 ViewModel을 만드는 수단. 구현은 App이 제공해 검색 화면에 주입한다 (계획 6절).
/// Presentation은 구체 UseCase·Repository를 만들지 않는다 (계획 3절)
protocol SearchResultViewModelFactory {
    func makeSearchResultViewModel(keyword: String) -> SearchResultViewModel
}
