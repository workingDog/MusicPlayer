//
//  ColorsModel.swift
//  MusicPlayer
//
//  Created by Ringo Wathelet on 2025/11/12.
//
import Foundation
import SwiftUI


@MainActor
@Observable
class ColorsModel {

    private static let defaultItemBackColor = Color(red: 4, green: 50, blue: 255).opacity(0.3)
    private static let defaultBackColor = Color(red: 255, green: 146, blue: 0).opacity(0.2)
    private static let defaultSliderColor = Color(red: 202, green: 39, blue: 118, opacity: 0.8)
    private static let defaultControlColor = Color(red: 148, green: 32, blue: 146)
    private static let defaultEqualiserColor = Color(red: 255, green: 185, blue: 45)
    private static let defaultTickmarkColor = Color(red: 0, green: 145, blue: 146)
    private static let defaultToolsColor = Color.primary
    private static let defaultTextColor = Color.primary
    
    var itembackColor = ColorsModel.defaultItemBackColor
    var backColor = ColorsModel.defaultBackColor
    var sliderColor = ColorsModel.defaultSliderColor
    var controlColor = ColorsModel.defaultControlColor
    var toolsColor = ColorsModel.defaultToolsColor
    var equaliserColor = ColorsModel.defaultEqualiserColor
    var tickmarkColor = ColorsModel.defaultTickmarkColor
    var textColor = ColorsModel.defaultTextColor

    // keys for UserDefaults
    static let keyItemBackColor: String = "itembackColor"
    static let keyBackColor: String = "backColor"
    static let keysliderColor: String = "sliderColor"
    static let keycontrolColor: String = "controlColor"
    static let keytickmarkColor: String = "tickmarkColor"
    static let keytoolsColorColor: String = "toolsColor"
    static let keyEqualiserColor: String = "equaliserColor"
    static let keyTextColor: String = "textColor"
    
    init() {
        retrieveSettings()
    }
    
    func doPrint() {
        print()
        print("itembackColor", itembackColor.rgbString())
        print("backColor", backColor.rgbString())
        print("sliderColor", sliderColor.rgbString())
        print("controlColor", controlColor.rgbString())
        print("equaliserColor", equaliserColor.rgbString())
        print("tickmarkColor", tickmarkColor.rgbString())
        print("textColor", textColor.rgbString())
        print()
    }
    
    // convenience color gradient
    var gradient: LinearGradient {
        LinearGradient(
            colors: [
                backColor.opacity(0.95),
                backColor.opacity(0.55),
                backColor.opacity(0.25)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
    
    // store settings in UserDefaults
    func storeSettings() {
        saveColor(itembackColor, key: ColorsModel.keyItemBackColor)
        saveColor(backColor, key: ColorsModel.keyBackColor)
        saveColor(sliderColor, key: ColorsModel.keysliderColor)
        saveColor(controlColor, key: ColorsModel.keycontrolColor)
        saveColor(tickmarkColor, key: ColorsModel.keytickmarkColor)
        saveColor(toolsColor, key: ColorsModel.keytoolsColorColor)
        saveColor(equaliserColor, key: ColorsModel.keyEqualiserColor)
        saveColor(textColor, key: ColorsModel.keyTextColor)
        
 //       doPrint()
    }
    
    // retrieve settings from UserDefaults
    func retrieveSettings() {
        itembackColor = retrieveColorFor(ColorsModel.keyItemBackColor)
            ?? ColorsModel.defaultItemBackColor
        
        backColor = retrieveColorFor(ColorsModel.keyBackColor)
            ?? ColorsModel.defaultBackColor
        
        sliderColor = retrieveColorFor(ColorsModel.keysliderColor)
            ?? ColorsModel.defaultSliderColor
        
        controlColor = retrieveColorFor(ColorsModel.keycontrolColor)
            ?? ColorsModel.defaultControlColor
        
        tickmarkColor = retrieveColorFor(ColorsModel.keytickmarkColor)
            ?? ColorsModel.defaultTickmarkColor
        
        toolsColor = retrieveColorFor(ColorsModel.keytoolsColorColor)
            ?? ColorsModel.defaultToolsColor
        
        equaliserColor = retrieveColorFor(ColorsModel.keyEqualiserColor)
            ?? ColorsModel.defaultEqualiserColor
        
        textColor = retrieveColorFor(ColorsModel.keyTextColor)
            ?? ColorsModel.defaultTextColor
    }
    
    func saveColor(_ color: Color, key: String) {
        guard let rgba = color.rgba() else { return }
        
        UserDefaults.standard.set(
            [rgba.r, rgba.g, rgba.b, rgba.a],
            forKey: key
        )
    }
    
    func retrieveColorFor(_ key: String) -> Color? {
        guard let values = UserDefaults.standard.array(forKey: key) as? [Double],
              values.count == 4 else { return nil }
        
        return Color(.sRGB, red: values[0], green: values[1], blue: values[2], opacity: values[3] )
    }

}
