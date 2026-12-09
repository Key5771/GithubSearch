//
//  GitHubRepoPage.swift
//  GithubSearch
//
//  Created by 김기현 on 12/9/26.
//

import Foundation

nonisolated struct GitHubRepoPage: Equatable, Sendable {
    let totalCount: Int       // total_count
    let items: [GitHubRepo]
}
