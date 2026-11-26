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
        //    Color.black.opacity(0.92).ignoresSafeArea()
            AppBackground().ignoresSafeArea()
            
            VStack(spacing: 0) {
                Text("Preset EQ")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.primary)
                    .padding(.bottom, 8)
                
                HStack(spacing: 2) {
                    ForEach(Preset.allCases) { preset in
                        Button {
                            playerManager.selectedPreset = preset
                        } label: {
                            Text(preset.rawValue)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(playerManager.selectedPreset == preset ? .black : .primary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(
                                    playerManager.selectedPreset == preset
                                        ? Color.cyan
                                        : Color.white.opacity(0.08)
                                )
                        }
                    }
                }
                .frame(width: 360)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .overlay {
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(.white.opacity(0.2), lineWidth: 1)
                }
                .padding(.bottom, 16)

                Chart {
                    ForEach([-12, -6, 0, 6, 12], id: \.self) { gain in
                        RuleMark(y: .value("Gain", gain))
                            .foregroundStyle(gain == 0 ? .white.opacity(0.55) : .white.opacity(0.15))
                            .lineStyle(StrokeStyle(lineWidth: gain == 0 ? 1.5 : 0.5))
                    }
                    ForEach(playerManager.audio.bands) { band in
                        LineMark(
                            x: .value("Frequency", band.frequency),
                            y: .value("Gain", band.gain)
                        )
                        .interpolationMethod(.catmullRom)
                        .lineStyle(StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                        .foregroundStyle(.cyan)
                        PointMark(
                            x: .value("Frequency", band.frequency),
                            y: .value("Gain", band.gain)
                        )
                        .symbol {
                            ZStack {
                                Circle()
                                    .fill(.cyan.opacity(0.18))
                                    .frame(width: 34, height: 34)
                                Circle()
                                    .fill(draggingID == band.id ? .red : .cyan)
                                    .frame(width: 18, height: 18)
                                Circle()
                                    .fill(.white.opacity(0.8))
                                    .frame(width: 6, height: 6)
                            }
                        }
                    }
                }
                .chartXScale(domain: 32...16_000, type: .log)
                .chartYScale(domain: -12...12)
                .chartXAxis {
                    AxisMarks(values: [32, 64, 125, 250, 500, 1_000, 2_000, 4_000, 8_000, 16_000]) { value in
                        AxisGridLine()
                            .foregroundStyle(.white.opacity(0.08))
                        AxisTick()
                            .foregroundStyle(.white.opacity(0.35))
                        AxisValueLabel {
                            if let frequency = value.as(Float.self) {
                                Text(formatFrequency(frequency))
                                    .foregroundStyle(.white.opacity(0.7))
                                    .font(.caption2.monospacedDigit())
                            }
                        }
                    }
                }
                .chartYAxis {
                    AxisMarks(values: [-12, -6, 0, 6, 12]) { value in
                        AxisGridLine()
                            .foregroundStyle(.white.opacity(0.08))
                        AxisTick()
                            .foregroundStyle(.white.opacity(0.35))
                        AxisValueLabel {
                            if let gain = value.as(Int.self) {
                                Text("\(gain > 0 ? "+" : "")\(gain)")
                                    .foregroundStyle(.white.opacity(0.7))
                                    .font(.caption2.monospacedDigit())
                            }
                        }
                    }
                }
                .chartPlotStyle { $0.background(
                            LinearGradient(
                                colors: [
                                    .black.opacity(0.9),
                                    .blue.opacity(0.06),
                                    .black.opacity(0.95)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .overlay {
                            RoundedRectangle(cornerRadius: 4)
                                .stroke(.white.opacity(0.18), lineWidth: 1)
                        }
                }
                .padding(.horizontal)
                .chartGesture { proxy in
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            if draggingID == nil {
                                draggingID = nearestBand(to: value.location, proxy: proxy)
                            }
                            guard let id = draggingID else { return }
                            guard let target: (x: Double, y: Double) =
                                proxy.value(at: value.location, as: (Double, Double).self)
                            else {
                                return
                            }
                            let gain = Float(target.y).clamped(to: -12...12)
                            playerManager.audio.setGain(gain, at: id)
                        }
                        .onEnded { _ in
                            draggingID = nil
                        }
                }
                HStack {
                    Text("-12")
                    Spacer()
                    Text("dB")
                    Spacer()
                    Text("+12")
                }
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.white.opacity(0.35))
                .padding(.horizontal, 28)
                .padding(.top, 4)
            }
            .padding(.top)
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
            let distance = hypot(position.x - location.x, position.y - location.y)
            if distance < nearestDistance {
                nearestDistance = distance
                nearestID = band.id
            }
        }
        return nearestDistance <= 30 ? nearestID : nil
    }
    private func formatFrequency(_ frequency: Float) -> String {
        if frequency >= 1_000 {
            let value = frequency / 1_000
            return value == floor(value) ? "\(Int(value))k" : "\(value)k"
        } else {
            return "\(Int(frequency))"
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
    
    @State private var draggingID: Int?
    
    var body: some View {
        @Bindable var playerManager = playerManager
        
        ZStack {
            AppBackground().ignoresSafeArea()
            
            VStack {
                Text("Preset EQ")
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
                .chartXScale(domain: 32...16_000, type: .log)
                .chartYScale(domain: -12...12)
                .chartXAxis {
                    AxisMarks(values: [32, 64, 125, 250, 500, 1_000, 2_000, 4_000, 8_000, 16_000]) { value in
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
*/
