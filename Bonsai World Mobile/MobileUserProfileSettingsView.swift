//
//  MobileUserProfileSettingsView.swift
//  Bonsai World
//
//  Settings → User Profile — Mac General + Gardens (phone navigation).
//

import SwiftUI

struct MobileUserProfileSettingsView: View {
    @Environment(DemoLibrary.self) private var library

    @State private var name: String = ""
    @State private var email: String = ""
    @State private var isShowingNewGarden = false

    var body: some View {
        Form {
            Section {
                TextField("Name", text: $name)
                    .textContentType(.name)
                    .onChange(of: name) { _, newValue in
                        library.setGrowerName(newValue)
                    }
                TextField("Email", text: $email)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .onChange(of: email) { _, newValue in
                        library.setGrowerEmail(newValue)
                    }
                // Language deferred — Documentation/Project/DeferredSettingsFeatures.md
            } header: {
                Text("General")
            } footer: {
                Text("Email is optional. Name is saved in your library and included in ZIP backups.")
                    .font(FaloTypography.caption)
            }

            Section {
                ForEach(library.orderedGardens) { garden in
                    NavigationLink {
                        GardenProfileView(gardenID: garden.id)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(garden.name)
                                .font(FaloTypography.caption)
                                .foregroundStyle(BonsaiWorldColors.textPrimary)
                            if !garden.city.isEmpty || !garden.country.isEmpty {
                                Text([garden.city, garden.country].filter { !$0.isEmpty }.joined(separator: ", "))
                                    .font(FaloTypography.caption)
                                    .foregroundStyle(BonsaiWorldColors.textSecondary)
                            }
                        }
                    }
                }

                Button("Add Garden") {
                    isShowingNewGarden = true
                }
                .font(FaloTypography.caption)
                .foregroundStyle(BonsaiWorldColors.accent)
            } header: {
                Text("Gardens")
            } footer: {
                Text("The Default Garden sets map context and future Weather / AI.")
                    .font(FaloTypography.caption)
            }
        }
        .scrollContentBackground(.hidden)
        .background(BonsaiWorldColors.canvas)
        .navigationTitle("User Profile")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            name = library.growerName
            email = library.growerEmail
        }
        .sheet(isPresented: $isShowingNewGarden) {
            NewGardenView { _ in
                isShowingNewGarden = false
            }
        }
    }
}
