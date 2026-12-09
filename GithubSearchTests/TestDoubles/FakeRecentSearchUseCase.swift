//
//  FakeRecentSearchUseCase.swift
//  GithubSearchTests
//
//  Created by 김기현 on 12/8/26.
//

import Foundation

@testable import GithubSearch

/// RecentSearchUseCase 대체. 호출을 기록하고, 지금 가진 목록을 돌려준다.
/// 정렬·10개 제한·중복 교체 같은 정책은 흉내 내지 않는다(Domain 테스트에서 확인).
/// ViewModel 테스트는 "UseCase가 돌려준 값을 반영하는지"만 이 Fake의 반환값과 비교해 확인한다.
final class FakeRecentSearchUseCase: RecentSearchUseCase {
    private(set) var searches: [RecentSearch]
    private(set) var addedKeywords: [String] = []
    private(set) var deletedKeywords: [String] = []
    private(set) var deleteAllCallCount = 0
    private let addedAt: Date

    init(searches: [RecentSearch] = [], addedAt: Date = Date(timeIntervalSince1970: 1_900_000_000)) {
        self.searches = searches
        self.addedAt = addedAt
    }

    func recentSearches() -> [RecentSearch] {
        searches
    }

    func add(keyword: String) {
        addedKeywords.append(keyword)
        let trimmed = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        searches.insert(RecentSearch(keyword: trimmed, searchedAt: addedAt), at: 0)
    }

    func delete(keyword: String) {
        deletedKeywords.append(keyword)
        searches.removeAll { $0.keyword == keyword }
    }

    func deleteAll() {
        deleteAllCallCount += 1
        searches = []
    }

    func suggestions(for input: String) -> [RecentSearch] {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        return searches.filter { $0.keyword.range(of: trimmed, options: .caseInsensitive) != nil }
    }
}
