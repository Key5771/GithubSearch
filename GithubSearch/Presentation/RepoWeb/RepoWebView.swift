//
//  RepoWebView.swift
//  GithubSearch
//
//  Created by 김기현 on 12/11/26.
//

import SwiftUI

/// 저장소 웹 화면 (계획 5절). 결과 목록에서 push로 열리고, 뒤로 가기로 결과 목록에 돌아간다.
/// 제목은 저장소 `name`, 본문은 `htmlURL` 페이지 (R4, P12)
struct RepoWebView: View {
    let name: String
    let url: URL

    var body: some View {
        WebKitView(url: url)
            .navigationTitle(name)
            .navigationBarTitleDisplayMode(.inline)
            .ignoresSafeArea(edges: .bottom)
    }
}
