//
//  DefaultRecentSearchUseCase.swift
//  GithubSearch
//
//  Created by 김기현 on 12/8/26.
//

import Foundation

nonisolated final class DefaultRecentSearchUseCase: RecentSearchUseCase {
    private static let maxCount = 10

    private let repository: RecentSearchRepository
    private let now: () -> Date

    /// 앱 실행 중 기준 목록. 항상 날짜 내림차순, 최대 10개를 유지한다.
    private var recent: [RecentSearch]

    init(repository: RecentSearchRepository, now: @escaping () -> Date) {
        self.repository = repository
        self.now = now
        self.recent = Array(repository.load()
            .sorted { $0.searchedAt > $1.searchedAt }
            .prefix(Self.maxCount))
    }

    func recentSearches() -> [RecentSearch] {
        recent
    }

    func add(keyword: String) {
        let trimmed = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        recent.removeAll { Self.isSame($0.keyword, trimmed) }
        recent.insert(RecentSearch(keyword: trimmed, searchedAt: now()), at: 0)
        recent = Array(recent.prefix(Self.maxCount))
        repository.save(recent)
    }

    func delete(keyword: String) {
        recent.removeAll { Self.isSame($0.keyword, keyword) }
        repository.save(recent)
    }

    func deleteAll() {
        recent = []
        repository.save(recent)
    }

    func suggestions(for input: String) -> [RecentSearch] {
        recent.filter { $0.keyword.range(of: input.trimmingCharacters(in: .whitespacesAndNewlines), options: .caseInsensitive) != nil }
    }

    /// 대소문자 무시로 같은 검색어인지
    private static func isSame(_ lhs: String, _ rhs: String) -> Bool {
        lhs.caseInsensitiveCompare(rhs) == .orderedSame
    }
}
