//
//  ContentView.swift
//  NHL
//
//  Created by Éric Spérano on 12/28/25.
//

import SwiftUI
import NHLAPI

struct PlayersView: View {
    @State private var players: [PlayerSearchResult] = []
    @State private var selectedPlayer: PlayerSearchResult?
    @State private var suggestions: [PlayerSearchResult] = []
    @State private var showSuggestions = false
    @State private var highlightedIndex = 0

    var body: some View {
        ZStack(alignment: .topLeading) {
            VStack(spacing: 0) {
                HStack {
                    PlayerSearchField(
                        selectedPlayer: $selectedPlayer,
                        suggestions: $suggestions,
                        showSuggestions: $showSuggestions,
                        highlightedIndex: $highlightedIndex,
                        onAdd: addPlayer
                    )
                    Button("Add") {
                        addPlayer()
                    }
                    .disabled(selectedPlayer == nil)
                }
                .padding()

                Divider()

                List(players) { player in
                    PlayerRow(player: player)
                }
            }

            if showSuggestions && !suggestions.isEmpty {
                suggestionsList
                    .padding(.leading, 16)
                    .padding(.top, 44)
                    .zIndex(10)
            }
        }
        .frame(minWidth: 400, minHeight: 300)
    }

    private var suggestionsList: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(Array(suggestions.enumerated()), id: \.element.id) { index, player in
                    PlayerSuggestionRow(player: player, isHighlighted: index == highlightedIndex)
                        .contentShape(Rectangle())
                        .onHover { hovering in
                            if hovering {
                                highlightedIndex = index
                            }
                        }
                        .onTapGesture {
                            selectPlayer(player)
                        }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: 200, alignment: .leading)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .shadow(color: .black.opacity(0.2), radius: 8, y: 4)
        .padding(.trailing, 80)
    }

    private func selectPlayer(_ player: PlayerSearchResult) {
        selectedPlayer = player
        showSuggestions = false
        suggestions = []
    }

    private func addPlayer() {
        guard let player = selectedPlayer else { return }
        if !players.contains(where: { $0.id == player.id }) {
            players.append(player)
        }
        selectedPlayer = nil
    }
}

struct PlayerRow: View {
    let player: PlayerSearchResult

    var body: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(player.name)
                    .fontWeight(.medium)
                HStack(spacing: 4) {
                    Text(player.position.rawValue)
                    if let team = player.teamAbbrev {
                        Text("•")
                        Text(team)
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            Spacer()
        }
    }
}

#Preview {
    PlayersView()
}
