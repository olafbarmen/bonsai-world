//
//  NurseryPropagationKind+AppRoute.swift
//  Bonsai World
//
//  Mac navigation mapping — domain kind lives in BonsaiCore.
//

import Foundation

extension NurseryPropagationKind {
    var route: AppRoute {
        switch self {
        case .cutting: .nurseryCuttings
        case .airLayer: .nurseryAirLayers
        case .grafting: .nurseryGrafting
        case .fieldTree: .nurseryFieldTree
        }
    }
}
