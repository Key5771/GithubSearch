//
//  GitHubAPIClient.swift
//  GithubSearch
//
//  Created by 김기현 on 12/9/26.
//

import Foundation

import Alamofire

/// GitHub API 요청을 실행한다 (계획 4절 Data, 오류 매핑)
/// 네트워크 설정을 생성자로 받아, 테스트가 Foundation 타입(URLProtocol)만으로 HTTP 응답을 대체할 수 있게 한다
nonisolated final class GitHubAPIClient {
    private let session: Session

    init(configuration: URLSessionConfiguration) {
        session = Session(configuration: configuration)
    }

    /// 엔드포인트를 요청하고 응답을 디코딩한다.
    /// 실패는 SearchError로만 던지고, 요청 작업이 취소되면 CancellationError로 끝낸다
    func request<Response: Decodable & Sendable>(_ endpoint: GitHubAPI) async throws -> Response {
        let response = await session.request(endpoint)
            .validate(statusCode: 200..<300)
            .serializingDecodable(Response.self, automaticallyCancelling: true)
            .response

        switch response.result {
        case .success(let value):
            return value
        case .failure(let error):
            throw mapError(error, statusCode: response.response?.statusCode)
        }
    }

    /// 계획 4절 오류 매핑. 순서: 취소 → 상태 코드 → 디코딩 → 네트워크
    /// 상태 코드를 디코딩보다 먼저 봐야 403 등의 오류 본문 디코딩 실패가 .decoding으로 가지 않는다
    private func mapError(_ error: AFError, statusCode: Int?) -> Error {
        if error.isExplicitlyCancelledError {
            return CancellationError()
        }
        
        if (error.underlyingError as? URLError)?.code == .cancelled {
            return Task.isCancelled ? CancellationError() : SearchError.network
        }

        if let statusCode, !(200..<300).contains(statusCode) {
            return statusCode == 403 || statusCode == 429
                ? SearchError.rateLimited
                : SearchError.server(statusCode: statusCode)
        }

        if error.isResponseSerializationError {
            return SearchError.decoding
        }

        // 연결 실패·시간 초과·오프라인, 요청 생성 실패
        return SearchError.network
    }
}
