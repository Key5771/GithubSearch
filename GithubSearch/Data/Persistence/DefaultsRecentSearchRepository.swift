//
//  DefaultsRecentSearchRepository.swift
//  GithubSearch
//
//  Created by 김기현 on 12/8/26.
//

import Foundation

nonisolated final class DefaultsRecentSearchRepository: RecentSearchRepository {
    private let userDefaults: UserDefaults

    init(userDefaults: UserDefaults) {
        // TODO(구현): 필요한 준비(저장 키 등)
        self.userDefaults = userDefaults
    }

    func load() -> [RecentSearch] {
        // TODO(구현): 저장된 목록을 받은 순서 그대로 돌려준다. 없거나 읽을 수 없으면 빈 목록
        []
    }

    func save(_ searches: [RecentSearch]) {
        // TODO(구현): 받은 목록을 그대로 저장한다. 실패해도 오류를 밖으로 보이지 않는다
    }
}
