//
//  EqualizerChart.swift
//  MusicPlayer
//
//  Created by Ringo Wathelet on 2026/10/03.
//
import SwiftUI
import Charts


struct EqualizerChart: View {
    @Environment(PlayerManager.self) private var playerManager
    
    @State private var draggingID: Int?
    
    var body: some View {
        @Bindable var playerManager = playerManager
        
        ZStack {
            AppBackground().ignoresSafeArea()
            
            VStack {
                Text("Preset")
                    .font(.title2)
                    .padding(.bottom, 5)
                
                Picker("", selection: $playerManager.selectedPreset) {
                    ForEach(Preset.allCases) { preset in
                        Text(preset.rawValue).tag(preset)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 360)
                .padding(.bottom, 10)
                
                Chart {
                    ForEach(playerManager.audio.bands) { band in
                        LineMark(
                            x: .value("Frequency", band.frequency),
                            y: .value("Gain", band.gain)
                        )
                        .interpolationMethod(.catmullRom)
                        
                        PointMark(
                            x: .value("Frequency", band.frequency),
                            y: .value("Gain", band.gain)
                        )
                        .symbol {
                            Circle()
                                .fill(draggingID == band.id ? .red : .blue.opacity(0.5))
                                .frame(width: 24, height: 24)
                        }
                    }
                }
                .chartXScale(domain: 0...16_000)
                .chartYScale(domain: -12...12)
                .chartXAxis {
                    AxisMarks(values: [32, 100, 1_000, 5_000, 10_000, 16_000]) { value in
                        AxisGridLine()
                        AxisTick()
                        AxisValueLabel {
                            if let frequency = value.as(Float.self) {
                                Text(formatFrequency(frequency))
                            }
                        }
                    }
                }
                .chartYAxis {
                    AxisMarks(values: [-12, -6, 0, 6, 12])
                }
                .padding()
                .chartPlotStyle {
                    $0
                        .background(.pink.opacity(0.06))
                        .border(.blue, width: 2)
                }
                .chartGesture { proxy in
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            if draggingID == nil {
                                draggingID = nearestBand(
                                    to: value.location,
                                    proxy: proxy
                                )
                            }
                            
                            guard let id = draggingID else { return }
                            
                            guard let target: (x: Double, y: Double) =
                                proxy.value(
                                    at: value.location,
                                    as: (Double, Double).self
                                )
                            else {
                                return
                            }
                            
                            let gain = Float(target.y)
                                .clamped(to: -12...12)
                            
                            playerManager.audio.setGain(gain, at: id)
                        }
                        .onEnded { _ in
                            draggingID = nil
                        }
                }
            }
        }
    }
    
    private func nearestBand(to location: CGPoint, proxy: ChartProxy) -> Int? {
        var nearestID: Int?
        var nearestDistance = CGFloat.infinity

        for band in playerManager.audio.bands {
            guard let xPosition = proxy.position(forX: band.frequency),
                  let yPosition = proxy.position(forY: band.gain)
            else {
                continue
            }
            let position = CGPoint(x: xPosition, y: yPosition)
            let distance = hypot(position.x - location.x,position.y - location.y)
            if distance < nearestDistance {
                nearestDistance = distance
                nearestID = band.id
            }
        }
        return nearestDistance <= 30 ? nearestID : nil
    }
    
    private func formatFrequency(_ frequency: Float) -> String {
        if frequency >= 1_000 {
            return "\(Int(frequency / 1_000)) kHz"
        } else {
            return "\(Int(frequency)) Hz"
        }
    }
}

private extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}




/*
struct EqualizerChart: View {
    @Environment(PlayerManager.self) private var playerManager
    
    @State private var chartData = (0..<9).map { ChartData(x: Double($0) * 100, y: Double($0) * 100) }
    @State private var draggingID: UUID?
    
    var body: some View {        @Bindable var playerManager = playerManager
        ZStack {
            AppBackground().ignoresSafeArea()
            
            VStack {
                Text("Preset").font(.title2).padding(.bottom, 5)
                Picker("", selection: $playerManager.selectedPreset) {
                    ForEach(Preset.allCases) { preset in
                        Text(preset.rawValue).tag(preset)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 360)
                .padding(.bottom, 10)
                
                Chart {
                    ForEach(chartData) { point in
                        LineMark(x: .value("X", point.x), y: .value("Y", point.y))
                            .symbol {
                                Circle()
                                    .fill(draggingID == point.id ? .red : .blue.opacity(0.5))
                                    .frame(width: 24)
                            }
                            .interpolationMethod(.catmullRom)
                    }
                }
                .padding()
                .chartPlotStyle { $0.background(.pink.opacity(0.06)).border(.blue, width: 2) }
                .chartGesture { proxy in
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            if let target: (x: Double, y: Double) = proxy.value(at: value.location, as: (Double, Double).self) {
                                if draggingID == nil {
                                    draggingID = chartData.first { abs($0.x - target.x) < 15 && abs($0.y - target.y) < 15 }?.id
                                } else if let id = draggingID, let i = chartData.firstIndex(where: { $0.id == id }) {
                                    chartData[i].x = target.x
                                    chartData[i].y = target.y
                                }
                            }
                        }
                        .onEnded { _ in draggingID = nil }
                }
            }
        }
    }
    
    private func formatFrequency(_ frequency: Float) -> String {
        if frequency >= 1_000 {
            return "\(Int(frequency / 1_000)) kHz"
        } else {
            return "\(Int(frequency)) Hz"
        }
    }
}

struct ChartData: Identifiable {
    let id = UUID()
    var x: Double
    var y: Double
}
*/
