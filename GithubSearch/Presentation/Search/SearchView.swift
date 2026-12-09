//
//  SearchView.swift
//  GithubSearch
//
//  Created by 김기현 on 12/9/26.
//

import SwiftUI

/// 검색 화면 (계획 5절). 화면은 `send(_:)`로 동작을 보내고 `state`만 읽는다 (계획 6절).
struct SearchView: View {
    @StateObject private var viewModel: SearchViewModel
    @State private var isSearchPresented = false

    init(viewModel: @autoclosure @escaping () -> SearchViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel())
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Search")
                .searchable(
                    text: queryBinding,
                    isPresented: $isSearchPresented,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "저장소 검색"
                )
                .onSubmit(of: .search) {
                    viewModel.send(.submit)
                }
                .onChange(of: isSearchPresented) { _, isPresented in
                    // 검색창의 `취소`: 시스템이 텍스트를 비우고 키보드를 내린 뒤 검색 상태를 끝낸다 (S14)
                    if !isPresented {
                        viewModel.send(.cancel)
                    }
                }
        }
        .onAppear {
            viewModel.send(.onAppear)
        }
    }

    /// 사용자가 검색창을 편집할 때만 `.queryChanged`를 보낸다.
    /// 제출·선택으로 ViewModel이 바꾼 query는 이 setter를 거치지 않는다 (S9 예외)
    private var queryBinding: Binding<String> {
        Binding(
            get: { viewModel.state.query },
            set: { viewModel.send(.queryChanged($0)) }
        )
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state.mode {
        case .recent:
            recentList
        case .autocomplete:
            autocompleteList
        case .result(let submission):
            // 임시 결과 화면: 짝 문서(search-result-plan.md) 5단계에서 실제 결과 목록으로 대체
            SearchResultPlaceholder(keyword: submission.keyword)
                .id(submission.id) // 같은 검색어 재제출도 새 화면으로 시작 (S10)
        }
    }

    // MARK: - 최근 검색 모드

    private var recentList: some View {
        List {
            // 최근 검색어가 없으면 영역 전체(제목, 전체삭제 포함)를 표시하지 않는다 (S15)
            if !viewModel.state.recentSearches.isEmpty {
                Section {
                    ForEach(viewModel.state.recentSearches, id: \.keyword) { search in
                        RecentSearchRow(
                            keyword: search.keyword,
                            onSelect: { viewModel.send(.select(keyword: search.keyword)) },
                            onDelete: { viewModel.send(.delete(keyword: search.keyword)) }
                        )
                    }
                } header: {
                    HStack {
                        Text("최근 검색")
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Spacer()
                        Button("전체삭제") {
                            viewModel.send(.deleteAll)
                        }
                        .font(.subheadline)
                    }
                    .textCase(nil)
                }
            }
        }
        .listStyle(.plain)
    }

    // MARK: - 자동완성 모드

    private var autocompleteList: some View {
        List(viewModel.state.suggestions, id: \.keyword) { search in
            Button {
                viewModel.send(.select(keyword: search.keyword))
            } label: {
                HStack {
                    Text(search.keyword)
                        .foregroundStyle(.primary)
                    Spacer()
                    Text(SearchDateText.text(for: search.searchedAt))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .listStyle(.plain)
    }
}

// MARK: - 행

private struct RecentSearchRow: View {
    let keyword: String
    let onSelect: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack {
            Button(action: onSelect) {
                Text(keyword)
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
            }
            // 한 행에 버튼이 둘이라 각각 따로 눌리도록 borderless로 둔다
            .buttonStyle(.borderless)

            Button(action: onDelete) {
                Image(systemName: "xmark")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("\(keyword) 삭제")
        }
    }
}

/// 결과 모드 임시 화면: 제출한 검색어만 보여 준다 (계획 1절 경계)
private struct SearchResultPlaceholder: View {
    let keyword: String

    var body: some View {
        VStack(spacing: 8) {
            Text(keyword)
                .font(.title3.bold())
            Text("검색 결과 영역 (요구사항 2에서 구현)")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
