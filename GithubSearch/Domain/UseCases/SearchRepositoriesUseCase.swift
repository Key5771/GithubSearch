//
//  SearchRepositoriesUseCase.swift
//  GithubSearch
//
//  Created by 김기현 on 12/9/26.
//

import Foundation

nonisolated protocol SearchRepositoriesUseCase {
    /// 실패는 SearchError로만 던진다. 요청 작업이 취소되면 SearchError로 바꾸지 않고 Swift 표준 취소 오류(CancellationError)로 끝낸다
    /// `page`는 1부터 시작한다
    func execute(keyword: String, page: Int) async throws -> GitHubRepoPage
}
