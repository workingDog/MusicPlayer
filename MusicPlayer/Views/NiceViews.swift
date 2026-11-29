//
//  NiceViews.swift
//  MusicPlayer
//
//  Created by Ringo Wathelet on 2026/01/02.
//
import SwiftUI


struct NiceTextField: View {
    @Environment(ColorsModel.self) var colorsModel
    
    let title: LocalizedStringKey
    @Binding var text: String
    
    var body: some View {
        VStack(alignment: .leading) {
            
            Text(title).font(.subheadline)
            
            HStack(spacing: 10) {
                TextField(title, text: $text)
                    .autocorrectionDisabled()
                    .noAutoCapitalization()
                    .textFieldStyle(.plain)
                    .foregroundColor(.primary)
                    .frame(minHeight: 35)
                    .padding(10)
                    .tint(.accentColor)
            }
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.accentColor.opacity(0.4))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.accentColor, lineWidth: 1.5)
            )
        }
    }
}

struct NiceTextEditor: View {
    @Environment(ColorsModel.self) var colorsModel
    
    @FocusState private var isEditorFocused: Bool
    
    let title: String
    @Binding var text: String
    
    var body: some View {
        VStack (alignment: .leading){
            
            Text(title).font(.subheadline)
            
            TextEditor(text: $text)
                .focused($isEditorFocused)
                .autocorrectionDisabled()
                .noAutoCapitalization()
                .font(.system(size: 20, weight: .medium))
                .foregroundColor(.primary)
                .multilineTextAlignment(.leading)
                .scrollContentBackground(.hidden)
                .tint(.accentColor)
#if os(iOS)
                .toolbar {
                    if isEditorFocused {
                        ToolbarItemGroup(placement: .keyboard) {
                            Spacer()
                            Button("Done") {
                                isEditorFocused = false
                            }
                            .foregroundStyle(Color.primary)
                        }
                    }
                }
#endif
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(.secondary)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(.secondary, lineWidth: 1.5)
                )
        }
        
    }
}

struct NiceRow: View {
    @Environment(ColorsModel.self) var colorsModel
    
    let title: String
    
    var body: some View {
        Text(title)
            .font(.headline.weight(.bold))
            .padding(6)
            .background(colorsModel.itembackColor)
            .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

struct NiceScrolTextBox: View {
    @Environment(ColorsModel.self) var colorsModel
    
    let title: String
    let text: String
    
    var body: some View {
        VStack(alignment: .leading) {
            Text(title)
                .font(.subheadline)
            
            ScrollView {
#if targetEnvironment(macCatalyst)
                TextEditor(text: .constant(text))
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
                    .tint(Color.accentColor)
                    .scrollDisabled(true)
                    .scrollContentBackground(.hidden)
#else
                Text(text)
                    .textSelection(.enabled)
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
                    .tint(Color.accentColor)
#endif
            }
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.accentColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(.secondary, lineWidth: 1.5)
            )
        }
    }
}

struct NiceText: View {
    @Environment(ColorsModel.self) var colorsModel
    
    let title: String
    let text: String
    
    var body: some View {
        VStack(alignment: .leading) {
            Text(title).font(.subheadline)
#if targetEnvironment(macCatalyst)
            TextEditor(text: .constant(text))
                .font(.system(size: 20, weight: .medium))
                .foregroundColor(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(8)
                .tint(Color.accentColor)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.accentColor)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(.secondary, lineWidth: 1.5)
                )
                .scrollDisabled(true)
                .scrollContentBackground(.hidden)
#else
            Text(text)
                .textSelection(.enabled)
                .font(.system(size: 20, weight: .medium))
                .foregroundColor(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(8)
                .tint(Color.accentColor)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.accentColor)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(.secondary, lineWidth: 1.5)
                )
#endif
        }
    }
}
