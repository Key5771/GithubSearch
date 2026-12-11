//
//  SearchResultView.swift
//  GithubSearch
//
//  Created by 김기현 on 12/10/26.
//

import SwiftUI

/// 검색 결과 영역 (계획 5절). 검색 화면의 결과 모드에서 보여 준다.
/// 화면은 `send(_:)`로 동작을 보내고 `state`만 읽는다 (계획 6절).
/// ViewModel은 소유자가 만든 객체를 관찰만 하고, 행 선택은 Coordinator에 알린다 (이동·의존성 전달 계획 4절)
struct SearchResultView: View {
    @ObservedObject private var viewModel: SearchResultViewModel
    private let coordinator: any SearchResultCoordinator
    /// 하단 로딩 표시의 식별자. 다음 페이지 요청이 시작될 때마다 바뀐다
    @State private var nextPageLoaderID = 0

    init(viewModel: SearchResultViewModel, coordinator: any SearchResultCoordinator) {
        self.viewModel = viewModel
        self.coordinator = coordinator
    }

    var body: some View {
        content
            .onAppear {
                // 다시 표시되어도(웹 화면에서 돌아옴 등) ViewModel이 요청하지 않고 상태를 유지한다 (P1)
                viewModel.send(.onAppear)
            }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state.phase {
        case .loading:
            // 첫 페이지 로딩
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)

        case .failed(let error):
            // 첫 페이지 실패: 문구 + 다시 시도
            RetryMessageView(message: SearchErrorMessage.text(for: error)) {
                viewModel.send(.retry)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

        case .empty:
            Text("검색 결과가 없습니다.")
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

        case .loaded:
            resultList
        }
    }

    // MARK: - 결과 목록

    private var resultList: some View {
        List {
            Section {
                ForEach(viewModel.state.items) { repo in
                    // 행 선택은 Coordinator에 알린다. 이동 화살표는 두지 않는다 (R6)
                    Button {
                        coordinator.showRepository(repo)
                    } label: {
                        SearchResultRepoRow(repo: repo)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .onAppear {
                        viewModel.send(.itemAppeared(repo))
                    }
                }
            } header: {
                // 총 개수는 `.loaded`일 때만 보인다
                Text(viewModel.totalCountText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .textCase(nil)
            } footer: {
                nextPageFooter
            }
        }
        .listStyle(.plain)
        // 목록 스크롤이 시작되면 키보드를 내린다. 검색 상태는 바뀌지 않는다 (키보드 내림 계획 K1, K2)
        .scrollDismissesKeyboard(.immediately)
        .onChange(of: viewModel.state.nextPageState) { _, newState in
            if newState == .loading {
                nextPageLoaderID += 1
            }
        }
    }

    /// 목록 하단: 다음 페이지 로딩 표시 또는 실패 문구 + 다시 시도
    @ViewBuilder
    private var nextPageFooter: some View {
        switch viewModel.state.nextPageState {
        case .loading:
            // List 안의 ProgressView는 한 번 사라졌다 다시 나타나면 애니메이션이 멈춘 채 보이지 않는다.
            // 요청이 시작될 때마다 새 식별자를 줘서 매번 새로 만든다 (다음 페이지 실패 후 다시 시도 포함)
            ProgressView()
                .id(nextPageLoaderID)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)

        case .failed(let error):
            RetryMessageView(message: SearchErrorMessage.text(for: error)) {
                viewModel.send(.retryNextPage)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)

        case .idle, .exhausted:
            EmptyView()
        }
    }
}

// MARK: - 오류 문구 + 다시 시도

private struct RetryMessageView: View {
    let message: String
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("다시 시도", action: onRetry)
                .buttonStyle(.bordered)
        }
    }
}
