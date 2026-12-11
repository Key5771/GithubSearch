//
//  FakeSearchResultViewModelFactory.swift
//  GithubSearchTests
//
//  Created by 김기현 on 12/11/26.
//

import Foundation

@testable import GithubSearch

/// SearchResultViewModelFactory 대체. 요청받은 검색어를 기록하고 기존 UseCase Fake로 결과 ViewModel을 만든다.
/// 만든 ViewModel은 참조로 잡지 않는다. 해제 검증이 이것에 의존한다 (계획 8절)
@MainActor
final class FakeSearchResultViewModelFactory: SearchResultViewModelFactory {
    private(set) var requestedKeywords: [String] = []

    func makeSearchResultViewModel(keyword: String) -> SearchResultViewModel {
        requestedKeywords.append(keyword)
        return SearchResultViewModel(keyword: keyword, useCase: FakeSearchRepositoriesUseCase())
    }
}
