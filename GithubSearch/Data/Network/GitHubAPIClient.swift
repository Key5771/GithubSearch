//
//  GitHubAPIClient.swift
//  GithubSearch
//
//  Created by 김기현 on 12/9/26.
//

import Foundation

/// GitHub API 요청을 실행한다 (계획 4절 Data, 오류 매핑)
/// 네트워크 설정을 생성자로 받아, 테스트가 Foundation 타입(URLProtocol)만으로 HTTP 응답을 대체할 수 있게 한다
nonisolated final class GitHubAPIClient {
    private let configuration: URLSessionConfiguration

    init(configuration: URLSessionConfiguration) {
        // TODO(구현): 이 설정으로 Alamofire Session을 만든다
        self.configuration = configuration
    }

    // TODO(구현): GitHubAPI 엔드포인트를 받아 요청·디코딩하는 메서드
    //             (네트워크 오류 → SearchError 매핑, 취소 → CancellationError 전파)
}
