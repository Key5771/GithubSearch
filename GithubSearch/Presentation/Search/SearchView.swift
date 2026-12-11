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
    private let resultViewModelFactory: SearchResultViewModelFactory

    init(
        viewModel: @autoclosure @escaping () -> SearchViewModel,
        resultViewModelFactory: SearchResultViewModelFactory
    ) {
        _viewModel = StateObject(wrappedValue: viewModel())
        self.resultViewModelFactory = resultViewModelFactory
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
            // 제출마다 결과 영역과 ViewModel을 새로 만든다 (S10).
            // 팩토리 호출은 autoclosure 안에 두어 처음 만들 때 한 번만 실행되게 한다
            SearchResultView(
                viewModel: resultViewModelFactory.makeSearchResultViewModel(keyword: submission.keyword)
            )
            .id(submission.id)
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
