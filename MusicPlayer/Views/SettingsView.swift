//
//  SettingsView.swift
//  BonOdori
//
//  Created by Ringo Wathelet on 2026/06/27.
//
import SwiftUI


struct SettingsView: View {
    @Environment(ColorsModel.self) var colorsModel
    
    @AppStorage("appLanguage") private var appLanguage = AppLanguage.systemDefault
    
    var title: String { appLanguage == "ja" ? "設定" : "Settings" }
    
    var body: some View {
        ZStack {
            AppBackground().ignoresSafeArea()
            
            VStack (alignment: .leading, spacing: 15) {
                Text("Language").font(.title2)
                Picker("", selection: $appLanguage) {
                    ForEach(AppLanguage.allCases) { lang in
                        Text(lang.displayName).tag(lang.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 250)  // 320
                .padding(15)
                
                Text("Colors").font(.title2)
                ColorSettingsView()
                
                Spacer()
            }
            .padding(15)
            .padding(.top, 20)
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear {
            colorsModel.storeSettings()
        }
    }
    
}
