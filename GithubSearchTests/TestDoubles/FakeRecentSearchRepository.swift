//
//  FakeRecentSearchRepository.swift
//  GithubSearchTests
//
//  Created by 김기현 on 12/8/26.
//

import Foundation

@testable import GithubSearch

/// 메모리에 저장하는 RecentSearchRepository.
/// `persistsSaves == false`이면 save 호출은 기록하지만 저장 내용은 바뀌지 않는다(저장 실패 흉내).
final class FakeRecentSearchRepository: RecentSearchRepository {
    private(set) var stored: [RecentSearch]
    private(set) var saveCallCount = 0
    private let persistsSaves: Bool

    init(stored: [RecentSearch] = [], persistsSaves: Bool = true) {
        self.stored = stored
        self.persistsSaves = persistsSaves
    }

    func load() -> [RecentSearch] {
        stored
    }

    func save(_ searches: [RecentSearch]) {
        saveCallCount += 1
        if persistsSaves {
            stored = searches
        }
    }
}
