//
//  LibraryCloseSaveModifier.swift
//  Bonsai World
//
//  Keeps the latest save closure and runs it only from LibraryCloseSave.flush().
//

import SwiftUI

@MainActor
final class LibraryCloseSaveBox {
    var save: () -> Void = {}
}

private struct LibraryCloseSaveModifier: ViewModifier {
    let save: () -> Void
    @State private var box = LibraryCloseSaveBox()
    @State private var token: UUID?

    func body(content: Content) -> some View {
        let _ = { box.save = save }()
        content
            .onAppear {
                guard token == nil else { return }
                token = LibraryCloseSave.add { [box] in
                    box.save()
                }
            }
            .onDisappear {
                if let token {
                    LibraryCloseSave.remove(token)
                }
                token = nil
            }
    }
}

extension View {
    /// Writes this screen when the app quits or leaves the foreground. Does nothing while it stays open.
    func saveWhenLibraryCloses(_ save: @escaping () -> Void) -> some View {
        modifier(LibraryCloseSaveModifier(save: save))
    }
}
