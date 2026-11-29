//
//  AppState.swift
//  MusicPlayer
//
//  Created by Ringo Wathelet on 2026/06/27.
//
import Foundation
import SwiftUI

@Observable
final class AppState {

    var path = NavigationPath()
    var selectedPracticeSet: PracticeSet?
    var selectedPracticeSong: PracticeSong?
    var isShowingPlayer = false
    
    init() { }

}
