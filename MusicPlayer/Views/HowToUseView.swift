//
//  HowToUseView.swift
//  BonOdori
//
//  Created by Ringo Wathelet on 2026/09/15.
//
import SwiftUI


struct HowToUseView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(ColorsModel.self) var colorsModel
    
    @AppStorage("appLanguage") private var appLanguage = AppLanguage.systemDefault
    
    var helpSections: [HelpSection] {
        switch AppLanguage(rawValue: appLanguage) ?? .english {

        case .english:
            [
                HelpSection(
                    title: "Playlists",
                    items: [
                        HelpItem(
                            symbol: "plus",
                            text: "Create a new playlist and add selected songs"
                        ),
                        HelpItem(
                            symbol: "hand.draw",
                            text: "Swipe right to left to delete a playlist"
                        )
                    ]
                ),
                
                HelpSection(
                    title: "Songs Library",
                    items: [
                        HelpItem(
                            symbol: "music.note.list",
                            text: "Display and interact with the whole library of songs"
                        ),
//                        HelpItem(
//                            symbol: "link.badge.plus",
//                            text: "Import links to more songs"
//                        ),
                        HelpItem(
                            symbol: "tray.and.arrow.down",
                            text: "Import songs into the BonOdori Files folder"
                        ),
                        HelpItem(
                            symbol: "arrow.up.arrow.down",
                            text: "Order songs by selected songs"
                        ),
                        HelpItem(
                            symbol: "square.and.arrow.up.fill",
                            text: "Share the selected songs"
                        ),
                        HelpItem(
                            symbol: "hand.draw",
                            text: "Swipe right to left to delete a song"
                        )
                    ]
                ),

                HelpSection(
                    title: "Settings",
                    items: [
                        HelpItem(
                            symbol: "gear",
                            text: "Open app settings, language and colors"
                        )
                    ]
                ),
                
                HelpSection(
                    title: "Music Player",
                    items: [
                        HelpItem(
                            symbol: "text.badge.plus",
                            text: "Select the songs you want in the playlist"
                        ),
                        HelpItem(
                            symbol: "speedometer",
                            text: "Change the playing speed"
                        ),
                        HelpItem(
                            symbol: "inset.filled.topthird.rectangle",
                            text: "Tap the title to rename the playlist"
                        ),
                        HelpItem(
                            symbol: "slider",
                            text: "Drag the slider to move through the song"
                        ),
                        HelpItem(
                            symbol: "hand.point.up.left.and.text",
                            text: "Long press, then drag a song to re-order"
                        )
                    ]
                ),

                HelpSection(
                    title: "External Speakers",
                    items: [
                        HelpItem(
                            symbol: "",
                            text: "Open the device Settings -> Bluetooth \nand select the speaker to use. \nOr use AirPlay."
                        )
                    ]
                ),

                HelpSection(
                    title: "Files",
                    items: [
                        HelpItem(
                            symbol: "",
                            text: "Adding songs to Files → On My iPhone → BonOdori \nis the same as importing files."
                        )
                    ]
                )
            ]

        case .japanese:
            [
                HelpSection(
                    title: "プレイリスト",
                    items: [
                        HelpItem(
                            symbol: "plus",
                            text: "新しいプレイリストを作成し、選択した曲を追加する"
                        ),
                        HelpItem(
                            symbol: "hand.draw",
                            text: "プレイリストを削除するには、右から左へスワイプしてください"
                        )
                    ]
                ),

                HelpSection(
                    title: "楽曲ライブラリ",
                    items: [
                        HelpItem(
                            symbol: "music.note.list",
                            text: "楽曲ライブラリ全体を表示し、操作する"
                        ),
//                        HelpItem(
//                            symbol: "link.badge.plus",
//                            text: "さらに多くの楽曲へのリンクを取り込む"
//                        ),
                        HelpItem(
                            symbol: "tray.and.arrow.down",
                            text: "「BonOdori」ファイルフォルダに曲をインポートする"
                        ),
                        HelpItem(
                            symbol: "arrow.up.arrow.down",
                            text: "選択した曲順に並べ替える"
                        ),
                        HelpItem(
                            symbol: "square.and.arrow.up.fill",
                            text: "選択した曲を共有する"
                        ),
                        HelpItem(
                            symbol: "hand.draw",
                            text: "曲を削除するには、右から左へスワイプしてください"
                        )
                    ]
                ),

                HelpSection(
                    title: "設定",
                    items: [
                        HelpItem(
                            symbol: "gear",
                            text: "アプリの設定を開き、「言語と色」を選択します"
                        )
                    ]
                ),
                
                HelpSection(
                    title: "音楽プレーヤー",
                    items: [
                        HelpItem(
                            symbol: "text.badge.plus",
                            text: "プレイリストに入れたい曲を選んでください"
                        ),
                        HelpItem(
                            symbol: "speedometer",
                            text: "再生速度を変更する"
                        ),
                        HelpItem(
                            symbol: "inset.filled.topthird.rectangle",
                            text: "タイトルをタップしてプレイリスト名を変更する"
                        ),
                        HelpItem(
                            symbol: "slider",
                            text: "スライダーをドラッグして曲の再生位置を移動します。"
                        ),
                        HelpItem(
                            symbol: "hand.point.up.left.and.text",
                            text: "曲を長押ししてドラッグすると、順番を変更できます"
                        )    
                    ]
                ),
                
                HelpSection(
                    title: "外部スピーカー",
                    items: [
                        HelpItem(
                            symbol: "",
                            text: "外部スピーカーを使用する場合は、iPhoneの「設定」を開き、「Bluetooth」を選択して、使用するスピーカーを選んでください。またはAirPlayを使用してください"
                        )
                    ]
                ),

                HelpSection(
                    title: "ファイル",
                    items: [
                        HelpItem(
                            symbol: "",
                            text: "「ファイル」→「iPhone上のファイル」→「BonOdori」フォルダにオーディオファイルを追加するのは、ファイルをインポートするのと同じです"
                        )
                    ]
                )
            ]
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground().ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                        ForEach(helpSections) { section in
                            VStack(alignment: .leading, spacing: 12) {
                                Text(section.title)
                                    .font(.title2.weight(.semibold))
                                    .foregroundStyle(Color.indigo)

                                VStack(alignment: .leading, spacing: 14) {
                                    ForEach(section.items) { item in
                                        Label {
                                            Text(item.text)
                                        } icon: {
                                            if !item.symbol.isEmpty {
                                                if item.symbol == "slider" {
                                                    SliderSymbolView()
                                                } else {
                                                    Image(systemName: item.symbol)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .font(.title3)
                    .padding()
                }
            }
            .toolbar {
                ToolbarItem(placement: .navigation) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct HelpSection: Identifiable {
    let id = UUID()
    let title: String
    let items: [HelpItem]
}

struct HelpItem: Identifiable {
    let id = UUID()
    let symbol: String
    let text: String
}

struct SliderSymbolView: View {
    @Environment(ColorsModel.self) var colorsModel
    
    var body: some View {
        ZStack(alignment: .leading) {
            Capsule().fill(.gray.opacity(0.25))
            Capsule().fill(colorsModel.sliderColor)
                .frame(width: 30)
        }
        .frame(width: 50, height: 15)
    }
    
}
