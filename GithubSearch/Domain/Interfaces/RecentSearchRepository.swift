//
//  RecentSearchRepository.swift
//  GithubSearch
//
//  Created by 김기현 on 12/8/26.
//

import Foundation

nonisolated protocol RecentSearchRepository {
    func load() -> [RecentSearch]
    func save(_ searches: [RecentSearch])
}
