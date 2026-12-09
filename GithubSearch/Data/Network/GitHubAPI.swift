//
//  GitHubAPI.swift
//  GithubSearch
//
//  Created by 김기현 on 12/9/26.
//

import Foundation

import Alamofire

/// GitHub API 엔드포인트 정의 (계획 4절 Data). API가 늘면 케이스를 추가한다
nonisolated enum GitHubAPI: URLRequestConvertible {
    private static let baseURL = "https://api.github.com"
    
    /// `GET https://api.github.com/search/repositories?q={keyword}&page={page}`
    case searchRepositories(keyword: String, page: Int)
    
    private var path: String {
        switch self {
        case .searchRepositories:
            return "/search/repositories"
        }
    }
    
    private var method: HTTPMethod {
        switch self {
        case .searchRepositories:
            return .get
        }
    }
    
    private var parameters: Parameters {
        switch self {
        case let .searchRepositories(keyword, page):
            return ["q": keyword, "page": page]
        }
    }

    func asURLRequest() throws -> URLRequest {
        let url = try Self.baseURL.asURL().appendingPathComponent(path)
        let request = try URLRequest(url: url, method: method)
        return try URLEncoding.queryString.encode(request, with: parameters)
    }
}
