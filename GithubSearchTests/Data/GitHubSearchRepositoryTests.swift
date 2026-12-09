//
//  GitHubSearchRepositoryTests.swift
//  GithubSearchTests
//
//  Created by 김기현 on 12/9/26.
//

import Foundation
import Testing

@testable import GithubSearch

/// Repository와 GitHubAPIClient를 함께 검증한다. HTTP 응답은 `StubURLProtocol`로 대체한다.
/// `StubURLProtocol`의 정적 상태를 공유하므로 순서대로 실행한다.
/// 취소 전파가 고장 나면 취소 테스트가 끝나지 않으므로 시간 제한을 둔다
@Suite(.serialized, .timeLimit(.minutes(1)))
struct GitHubSearchRepositoryTests {

    // MARK: - Helpers

    private func makeSUT(reply: StubURLProtocol.Reply) -> GitHubSearchRepository {
        StubURLProtocol.reset(reply: reply)
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return GitHubSearchRepository(client: GitHubAPIClient(configuration: configuration))
    }

    private func ok(_ json: String) -> StubURLProtocol.Reply {
        .http(statusCode: 200, body: Data(json.utf8))
    }

    /// 응답 항목 하나. `ownerExtra`·`htmlURL`에 JSON 조각을 넣어 필드 형태를 바꾼다
    private func itemJSON(
        id: Int,
        name: String,
        login: String,
        ownerExtra: String,
        htmlURL: String
    ) -> String {
        """
        {"id":\(id),"name":"\(name)","full_name":"\(login)/\(name)",\
        "owner":{"login":"\(login)"\(ownerExtra)},\
        "html_url":\(htmlURL),"description":"설명문은 쓰지 않는다"}
        """
    }

    private func pageJSON(totalCount: Int, items: [String]) -> String {
        #"{"total_count":\#(totalCount),"incomplete_results":false,"items":[\#(items.joined(separator: ","))]}"#
    }

    private func validItemJSON(id: Int = 44_838_949, name: String = "swift", login: String = "apple") -> String {
        itemJSON(
            id: id,
            name: name,
            login: login,
            ownerExtra: #","avatar_url":"https://avatars.githubusercontent.com/u/\#(id)?v=4""#,
            htmlURL: #""https://github.com/\#(login)/\#(name)""#
        )
    }

    private func onlyRequestURL() throws -> URLComponents {
        let request = try #require(StubURLProtocol.requests.first)
        try #require(StubURLProtocol.requests.count == 1)
        let url = try #require(request.url)
        return try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
    }

    /// 요청이 stub에 도착하면 true, 그 전에 작업이 끝나면 false. true면 작업을 취소한 상태로 돌아온다
    private func waitUntilRequestedThenCancel(_ task: Task<GitHubRepoPage, Error>) async -> Bool {
        await withTaskGroup(of: Bool.self) { group in
            group.addTask { await StubURLProtocol.waitForRequest() }
            group.addTask {
                _ = await task.result
                return false
            }
            let requested = await group.next() ?? false
            task.cancel()
            group.cancelAll()
            return requested
        }
    }

    // MARK: - 요청 (계획 4절 Data)

    // AC2-07, 계획 8절 "요청이 GET https://api.github.com/search/repositories이고 쿼리가 q, page뿐이다"
    @Test func search_sendsGETToSearchRepositoriesWithOnlyQAndPage() async throws {
        let sut = makeSUT(reply: ok(pageJSON(totalCount: 0, items: [])))

        _ = try? await sut.search(keyword: "swift", page: 2)

        let request = try #require(StubURLProtocol.requests.first)
        #expect(request.httpMethod == "GET")
        let components = try onlyRequestURL()
        #expect(components.scheme == "https")
        #expect(components.host == "api.github.com")
        #expect(components.path == "/search/repositories")
        let items = components.queryItems ?? []
        #expect(items.map(\.name).sorted() == ["page", "q"])
        #expect(items.first { $0.name == "q" }?.value == "swift")
        #expect(items.first { $0.name == "page" }?.value == "2")
    }

    // AC2-07, 계획 8절 "공백·+·한글이 들어간 검색어가 q로 인코딩되어 전달되고, 디코딩하면 원래 검색어와 같다"
    @Test func search_encodesKeywordWithSpacePlusAndKorean() async throws {
        let keyword = "swift ui+스위프트"
        let sut = makeSUT(reply: ok(pageJSON(totalCount: 0, items: [])))

        _ = try? await sut.search(keyword: keyword, page: 1)

        let components = try onlyRequestURL()
        // 인코딩된 그대로의 값: 공백·+·한글이 날것으로 남지 않는다 (+가 남으면 서버가 공백으로 읽는다)
        let encoded = try #require(components.percentEncodedQueryItems?.first { $0.name == "q" }?.value)
        #expect(!encoded.contains(" "))
        #expect(!encoded.contains("+"))
        #expect(!encoded.contains("스위프트"))
        // 디코딩하면 원래 검색어
        #expect(components.queryItems?.first { $0.name == "q" }?.value == keyword)
    }

    // MARK: - 응답 매핑 (계획 4절 Data)

    // AC2-02, AC2-04, 계획 8절 "응답 필드가 GitHubRepo·GitHubRepoPage로 4절 매핑대로 바뀐다"
    @Test func search_mapsResponseFieldsToPage() async throws {
        let json = pageJSON(totalCount: 266_714, items: [
            validItemJSON(id: 44_838_949, name: "swift", login: "apple"),
            validItemJSON(id: 790_019, name: "SwiftyJSON", login: "SwiftyJSON"),
        ])
        let sut = makeSUT(reply: ok(json))

        let page = try await sut.search(keyword: "swift", page: 1)

        let expected = try GitHubRepoPage(totalCount: 266_714, items: [
            GitHubRepo(
                id: 44_838_949,
                name: "swift",
                ownerLogin: "apple",
                avatarURL: URL(string: "https://avatars.githubusercontent.com/u/44838949?v=4"),
                htmlURL: #require(URL(string: "https://github.com/apple/swift"))
            ),
            GitHubRepo(
                id: 790_019,
                name: "SwiftyJSON",
                ownerLogin: "SwiftyJSON",
                avatarURL: URL(string: "https://avatars.githubusercontent.com/u/790019?v=4"),
                htmlURL: #require(URL(string: "https://github.com/SwiftyJSON/SwiftyJSON"))
            ),
        ])
        #expect(page == expected)
    }

    // AC2-21, 계획 8절 "avatar_url이 없거나 잘못되면 avatarURL == nil"
    @Test(arguments: [
        "",                          // 키 없음
        #","avatar_url":null"#,      // null
        #","avatar_url":"""#,        // 빈 문자열
        #","avatar_url":"not a url""#,                         // URL 형태가 아님
        #","avatar_url":"avatars.githubusercontent.com/u/1""#, // scheme·host 없는 상대 주소
    ])
    func search_whenAvatarURLMissingOrInvalid_mapsToNilAndKeepsItem(ownerExtra: String) async throws {
        let item = itemJSON(id: 1, name: "swift", login: "apple", ownerExtra: ownerExtra, htmlURL: #""https://github.com/apple/swift""#)
        let sut = makeSUT(reply: ok(pageJSON(totalCount: 1, items: [item])))

        let page = try await sut.search(keyword: "swift", page: 1)

        let repo = try #require(page.items.first)
        #expect(page.items.count == 1)
        #expect(repo.avatarURL == nil)
        #expect(repo.name == "swift")
        #expect(repo.ownerLogin == "apple")
    }

    // AC2-22, 계획 8절 "html_url이 잘못된 항목은 빠진다" (http·https scheme과 host가 있는 절대 URL만 받는다)
    @Test(arguments: [
        #""""#,                            // 빈 문자열
        "null",                            // null
        #""not a url""#,                   // URL 형태가 아님
        #""github.com/someone/broken""#,   // scheme·host 없는 상대 주소
        #""ftp://github.com/someone/broken""#, // 웹 화면으로 열 수 없는 scheme
    ])
    func search_whenHTMLURLInvalid_dropsOnlyThatItem(htmlURL: String) async throws {
        let invalid = itemJSON(
            id: 2,
            name: "broken",
            login: "someone",
            ownerExtra: #","avatar_url":"https://avatars.githubusercontent.com/u/2?v=4""#,
            htmlURL: htmlURL
        )
        let json = pageJSON(totalCount: 2, items: [validItemJSON(id: 1, name: "swift", login: "apple"), invalid])
        let sut = makeSUT(reply: ok(json))

        let page = try await sut.search(keyword: "swift", page: 1)

        #expect(page.items.map(\.id) == [1])
        #expect(page.totalCount == 2)
    }

    // MARK: - 오류 매핑 (계획 4절 오류 매핑 표)

    // AC2-24, 계획 8절 "연결 실패 → .network" (연결 실패, 타임아웃, 오프라인)
    @Test(arguments: [URLError.Code.cannotConnectToHost, .timedOut, .notConnectedToInternet])
    func search_whenConnectionFails_throwsNetwork(code: URLError.Code) async {
        let sut = makeSUT(reply: .failure(code))

        await #expect(throws: SearchError.network) {
            _ = try await sut.search(keyword: "swift", page: 1)
        }
    }

    // AC2-25, 계획 8절 "403·429 → .rateLimited"
    @Test(arguments: [403, 429])
    func search_whenRateLimitStatus_throwsRateLimited(statusCode: Int) async {
        let sut = makeSUT(reply: .http(statusCode: statusCode, body: Data(#"{"message":"API rate limit exceeded"}"#.utf8)))

        await #expect(throws: SearchError.rateLimited) {
            _ = try await sut.search(keyword: "swift", page: 1)
        }
    }

    // AC2-24, 계획 4절 오류 매핑 "작업 취소 없이 발생한 URLError.cancelled는 .network"
    // 취소로 처리하면 ViewModel이 상태를 바꾸지 않아(P11) 로딩에서 멈출 수 있다
    @Test func search_whenURLErrorCancelledWithoutTaskCancellation_throwsNetwork() async {
        let sut = makeSUT(reply: .failure(.cancelled))

        await #expect(throws: SearchError.network) {
            _ = try await sut.search(keyword: "swift", page: 1)
        }
    }

    // AC2-26, 계획 8절 "500 → .server(statusCode: 500)" (그 밖의 2xx가 아닌 상태)
    @Test(arguments: [422, 500])
    func search_whenOtherNon2xxStatus_throwsServerWithStatusCode(statusCode: Int) async {
        let sut = makeSUT(reply: .http(statusCode: statusCode, body: Data(#"{"message":"error"}"#.utf8)))

        await #expect(throws: SearchError.server(statusCode: statusCode)) {
            _ = try await sut.search(keyword: "swift", page: 1)
        }
    }

    // AC2-25, AC2-26, 계획 4절 "2xx가 아닌 응답은 본문과 관계없이 오류" (본문이 결과 형태로 디코딩되더라도)
    @Test(arguments: [(403, SearchError.rateLimited), (500, SearchError.server(statusCode: 500))])
    func search_whenNon2xxStatusWithDecodableBody_throwsStatusError(statusCode: Int, expected: SearchError) async {
        let body = Data(pageJSON(totalCount: 1, items: [validItemJSON()]).utf8)
        let sut = makeSUT(reply: .http(statusCode: statusCode, body: body))

        await #expect(throws: expected) {
            _ = try await sut.search(keyword: "swift", page: 1)
        }
    }

    // AC2-26, 계획 8절 "해석 불가 본문 → .decoding"
    @Test(arguments: [
        "not json",                // JSON이 아님
        "",                        // 빈 본문
        #"{"items":[]}"#,          // 필수 키(total_count) 없음
    ])
    func search_when2xxBodyIsUnreadable_throwsDecoding(body: String) async {
        let sut = makeSUT(reply: .http(statusCode: 200, body: Data(body.utf8)))

        await #expect(throws: SearchError.decoding) {
            _ = try await sut.search(keyword: "swift", page: 1)
        }
    }

    // MARK: - 취소 (계획 4절 SearchRepository 주석)

    // 계획 8절 "요청 작업이 취소되면 SearchError가 아닌 CancellationError로 끝난다"
    @Test func search_whenTaskCancelled_throwsCancellationError() async throws {
        let sut = makeSUT(reply: .hang)
        let task = Task { try await sut.search(keyword: "swift", page: 1) }

        let requested = await waitUntilRequestedThenCancel(task)

        try #require(requested) // Given: 요청이 진행 중일 때 취소했다
        await #expect(throws: CancellationError.self) {
            _ = try await task.value
        }
    }
}
