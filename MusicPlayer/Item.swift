//
//  Item.swift
//  MusicPlayer
//
//  Created by Ringo Wathelet on 2026/09/30.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
