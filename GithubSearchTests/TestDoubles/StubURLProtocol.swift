//
//  StubURLProtocol.swift
//  GithubSearchTests
//
//  Created by 김기현 on 12/9/26.
//

import Foundation
import os

/// 실제 네트워크 대신 정해 둔 HTTP 응답을 돌려주는 URLProtocol.
/// 상태가 정적이므로 이 프로토콜을 쓰는 테스트 스위트는 `.serialized`로 실행한다.
final class StubURLProtocol: URLProtocol {
    enum Reply: Sendable {
        case http(statusCode: Int, body: Data)
        case failure(URLError.Code)
        /// 응답하지 않고 요청을 붙잡아 둔다 (취소 테스트용)
        case hang
    }

    private struct State {
        var reply: Reply = .hang
        var requests: [URLRequest] = []
        var requestStarted: AsyncStream<Void>.Continuation?
        var requestStartedStream: AsyncStream<Void>?
    }

    private static let state = OSAllocatedUnfairLock(initialState: State())

    /// 다음 요청들에 돌려줄 응답을 정하고, 기록을 지운다
    static func reset(reply: Reply) {
        let (stream, continuation) = AsyncStream<Void>.makeStream()
        state.withLock {
            $0.requestStarted?.finish()
            $0 = State(reply: reply, requests: [], requestStarted: continuation, requestStartedStream: stream)
        }
    }

    /// 지금까지 받은 요청
    static var requests: [URLRequest] {
        state.withLock { $0.requests }
    }

    /// 요청이 도착하면 true, 그 전에 기다리는 작업이 취소되면 false
    static func waitForRequest() async -> Bool {
        guard let stream = state.withLock({ $0.requestStartedStream }) else { return false }
        for await _ in stream {
            return true
        }
        return false
    }

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        let request = self.request
        let reply = Self.state.withLock { state -> Reply in
            state.requests.append(request)
            state.requestStarted?.yield()
            return state.reply
        }

        switch reply {
        case .http(let statusCode, let body):
            guard
                let url = request.url,
                let response = HTTPURLResponse(url: url, statusCode: statusCode, httpVersion: "HTTP/1.1", headerFields: ["Content-Type": "application/json"])
            else {
                client?.urlProtocol(self, didFailWithError: URLError(.badURL))
                return
            }
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: body)
            client?.urlProtocolDidFinishLoading(self)
        case .failure(let code):
            client?.urlProtocol(self, didFailWithError: URLError(code))
        case .hang:
            break
        }
    }

    override func stopLoading() {}
}
