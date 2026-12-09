//
//  SearchError.swift
//  GithubSearch
//
//  Created by 김기현 on 12/9/26.
//

import Foundation

nonisolated enum SearchError: Error, Equatable, Sendable {
    case network              // 연결 실패, 타임아웃
    case rateLimited          // 요청 한도 초과
    case server(statusCode: Int)
    case decoding
}
