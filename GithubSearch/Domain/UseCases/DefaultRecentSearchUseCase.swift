//
//  DefaultRecentSearchUseCase.swift
//  GithubSearch
//
//  Created by 김기현 on 12/8/26.
//

import Foundation

nonisolated final class DefaultRecentSearchUseCase: RecentSearchUseCase {
    private let repository: RecentSearchRepository
    private let now: () -> Date

    init(repository: RecentSearchRepository, now: @escaping () -> Date) {
        // TODO(구현): 앱 실행 중 기준이 될 최근 검색어 목록 준비
        self.repository = repository
        self.now = now
    }

    func recentSearches() -> [RecentSearch] {
        // TODO(구현): 날짜 내림차순, 최대 10개
        []
    }

    func add(keyword: String) {
        // TODO(구현): 공백 제거, 공백뿐이면 무시, 대소문자 무시 중복 교체, 현재 시각으로 맨 앞, 10개 제한, 저장
    }

    func delete(keyword: String) {
        // TODO(구현): 대소문자 무시로 같은 검색어 삭제, 저장
    }

    func deleteAll() {
        // TODO(구현): 모두 삭제, 저장
    }

    func suggestions(for input: String) -> [RecentSearch] {
        // TODO(구현): 입력을 포함하는 최근 검색어, 대소문자 무시, 날짜 내림차순
        []
    }
}
