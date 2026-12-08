//
//  DefaultsRecentSearchRepository.swift
//  GithubSearch
//
//  Created by 김기현 on 12/8/26.
//

import Foundation

nonisolated final class DefaultsRecentSearchRepository: RecentSearchRepository {
    private let key = "RECENT_SEARCH_KEYWORD"
    private let userDefaults: UserDefaults

    init(userDefaults: UserDefaults) {
        self.userDefaults = userDefaults
    }

    func load() -> [RecentSearch] {
        guard let data = userDefaults.data(forKey: key),
              let stored = try? JSONDecoder().decode([StoredRecentSearch].self, from: data) else {
            return []
        }
        return stored.map { $0.entity }
    }

    func save(_ searches: [RecentSearch]) {
        guard let data = try? JSONEncoder().encode(searches.map(StoredRecentSearch.init)) else { return }
        userDefaults.set(data, forKey: key)
    }
}

/// UserDefaults 저장 형식. Data 계층 밖에 노출하지 않는다.
nonisolated private struct StoredRecentSearch: Codable {
    let keyword: String
    let searchedAt: Date

    init(_ search: RecentSearch) {
        keyword = search.keyword
        searchedAt = search.searchedAt
    }

    var entity: RecentSearch {
        RecentSearch(keyword: keyword, searchedAt: searchedAt)
    }
}
