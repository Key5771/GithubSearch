//
//  RecentSearch.swift
//  GithubSearch
//
//  Created by 김기현 on 12/8/26.
//

import Foundation

nonisolated struct RecentSearch: Equatable, Sendable {
    let keyword: String      // 사용자가 마지막으로 입력한 표기 그대로 (앞뒤 공백 제거)
    let searchedAt: Date     // 마지막으로 검색한 시각
}
