//
//  SearchPolicy.swift
//  GithubSearch
//
//  Created by 김기현 on 12/9/26.
//

import Foundation

nonisolated enum SearchPolicy {
    static let pageSize = 30       // 2절 페이지 크기, API 기본값
    static let maxResults = 1000   // 2절 페이지 상한, GitHub 검색당 최대 결과 수
}
