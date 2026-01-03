//
//  PlayerSearchField.swift
//  NHL
//
//  Created by Éric Spérano on 12/30/25.
//

import SwiftUI
import NHLAPI

struct PlayerSearchField: View {
    @Binding var selectedPlayer: PlayerSearchResult?
    @Binding var suggestions: [PlayerSearchResult]
    @Binding var showSuggestions: Bool
    @Binding var highlightedIndex: Int
    var onAdd: () -> Void = {}

    @State private var searchText = ""
    @State private var isSearching = false
    @State private var searchTask: Task<Void, Never>?

    private let client = NHLClient()
    private let debounceDelayNanoseconds: UInt64 = 300_000_000 // 300ms
    private let searchLimit = 10

    var body: some View {
        TextField("Search player...", text: $searchText)
            .textFieldStyle(.roundedBorder)
            .onChange(of: searchText) { _, newValue in
                handleSearchTextChange(newValue)
            }
            .onSubmit {
                if showSuggestions && !suggestions.isEmpty {
                    selectPlayer(suggestions[highlightedIndex])
                } else if selectedPlayer != nil {
                    onAdd()
                    searchText = ""
                }
            }
            .onKeyPress(.downArrow) {
                if showSuggestions && !suggestions.isEmpty {
                    highlightedIndex = min(highlightedIndex + 1, suggestions.count - 1)
                }
                return .handled
            }
            .onKeyPress(.upArrow) {
                if showSuggestions && !suggestions.isEmpty {
                    highlightedIndex = max(highlightedIndex - 1, 0)
                }
                return .handled
            }
            .onKeyPress(.escape) {
                showSuggestions = false
                return .handled
            }
    }

    func selectPlayer(_ player: PlayerSearchResult) {
        selectedPlayer = player
        searchText = player.name
        showSuggestions = false
        suggestions = []
    }

    private func handleSearchTextChange(_ query: String) {
        searchTask?.cancel()

        guard !query.isEmpty else {
            suggestions = []
            showSuggestions = false
            return
        }

        searchTask = Task {
            do {
                try await Task.sleep(nanoseconds: debounceDelayNanoseconds)
            } catch {
                return // Task was cancelled
            }

            guard !Task.isCancelled else { return }

            await performSearch(query: query)
        }
    }

    private func performSearch(query: String) async {
        isSearching = true
        defer { isSearching = false }

        let searchTerms = query
            .lowercased()
            .split(separator: " ")
            .map(String.init)
            .filter { !$0.isEmpty }

        guard !searchTerms.isEmpty else { return }

        do {
            let results = try await client.searchPlayers(query: query, limit: 50)

            guard !Task.isCancelled else { return }

            let filtered = results.filter { player in
                let name = player.name.lowercased()
                return searchTerms.allSatisfy { name.contains($0) }
            }

            await MainActor.run {
                suggestions = Array(filtered.prefix(searchLimit))
                highlightedIndex = 0
                showSuggestions = true
            }
        } catch {
            await MainActor.run {
                suggestions = []
                showSuggestions = false
            }
        }
    }
}

struct PlayerSuggestionRow: View {
    let player: PlayerSearchResult
    let isHighlighted: Bool

    private var secondaryColor: Color {
        isHighlighted ? .white.opacity(0.8) : .secondary
    }

    private var tertiaryColor: Color {
        isHighlighted ? .white.opacity(0.6) : .gray
    }

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(player.name)
                    .fontWeight(.medium)

                HStack(spacing: 4) {
                    Text(player.position.rawValue)
                        .foregroundStyle(secondaryColor)
                    if let teamAbbrev = player.teamAbbrev {
                        Text("•")
                            .foregroundStyle(tertiaryColor)
                        Text(teamAbbrev)
                            .foregroundStyle(secondaryColor)
                    }
                }
                .font(.caption)
            }

            Spacer()
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .foregroundStyle(isHighlighted ? .white : .primary)
        .background(isHighlighted ? Color.accentColor : .clear)
        .clipShape(RoundedRectangle(cornerRadius: 4))
        .contentShape(Rectangle())
    }
}

#Preview {
    @Previewable @State var selectedPlayer: PlayerSearchResult?
    @Previewable @State var suggestions: [PlayerSearchResult] = []
    @Previewable @State var showSuggestions = false
    @Previewable @State var highlightedIndex = 0

    VStack {
        PlayerSearchField(
            selectedPlayer: $selectedPlayer,
            suggestions: $suggestions,
            showSuggestions: $showSuggestions,
            highlightedIndex: $highlightedIndex
        )
        .frame(width: 300)

        if let player = selectedPlayer {
            Text("Selected: \(player.name)")
                .padding(.top)
        }
    }
    .padding()
}
