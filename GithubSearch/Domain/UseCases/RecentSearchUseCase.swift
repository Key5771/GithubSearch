//
//  RecentSearchUseCase.swift
//  GithubSearch
//
//  Created by 김기현 on 12/8/26.
//

import Foundation

nonisolated protocol RecentSearchUseCase {
    /// 날짜 내림차순, 최대 10개
    func recentSearches() -> [RecentSearch]
    /// 공백만 있는 검색어는 무시한다
    func add(keyword: String)
    /// 대소문자 무시로 같은 검색어를 지운다
    func delete(keyword: String)
    func deleteAll()
    /// 입력(앞뒤 공백 제거)을 포함하는 최근 검색어, 대소문자 무시, 날짜 내림차순. 공백뿐인 입력은 빈 목록
    func suggestions(for input: String) -> [RecentSearch]
}
