//
//  Sensors.swift
//  Tests
//

import XCTest
import Cocoa
@testable import Kit
@testable import Sensors

class SensorsTests: XCTestCase {
    private func popupChart(for sensor: Sensor) throws -> LineChartView {
        let popup = Popup()
        popup.prepareForDisplay()
        popup.setup([sensor])
        popup.usageCallback([sensor])
        
        let updated = self.expectation(description: "Popup history updated")
        DispatchQueue.main.async {
            updated.fulfill()
        }
        self.wait(for: [updated], timeout: 2)
        
        let sensorView = try XCTUnwrap(popup.arrangedSubviews.compactMap({ $0 as? SensorView }).first)
        let valueView = try XCTUnwrap(sensorView.arrangedSubviews.compactMap({ $0 as? ValueSensorView }).first)
        valueView.callback()
        
        let chartSensorView = try XCTUnwrap(sensorView.arrangedSubviews.compactMap({ $0 as? ChartSensorView }).first)
        return try XCTUnwrap(chartSensorView.arrangedSubviews.compactMap({ $0 as? LineChartView }).first)
    }
    
    func testPopupChartTooltipMatchesRowFormattingForPowerVoltageCurrentEnergy() throws {
        let cases: [(SensorType, Double, String)] = [
            (.power, 0.45, "0.45W"),
            (.power, 1.12, "1.12W"),
            (.power, 3.72, "3.72W"),
            (.power, 125.4, "125W"),
            (.voltage, 1.36, "1.360V"),
            (.voltage, 12.045, "12.045V"),
            (.current, 0.45, "0.45A"),
            (.energy, 0.45, "0.45Wh")
        ]
        
        for (type, value, expected) in cases {
            var sensor = Sensor(key: "TEST_\(type.rawValue)", name: "Test \(type.rawValue)", group: .sensor, type: type, platforms: Platform.all)
            sensor.value = value
            let chart = try self.popupChart(for: sensor)
            let sample = try XCTUnwrap(chart.latestHistorySample())
            XCTAssertEqual(sensor.formattedPopupValue, expected)
            XCTAssertEqual(chart.toolTipValue(for: sample), expected, "Mismatch for \(type.rawValue) value \(value)")
        }
    }
    
    func testPopupChartTooltipMatchesRowFormattingForTemperatureUnits() throws {
        let original = Store.shared.string(key: "temperature_units", defaultValue: "system")
        defer {
            Store.shared.set(key: "temperature_units", value: original)
        }
        
        var sensor = Sensor(key: "TEST_TEMP", name: "Test Temp", group: .CPU, type: .temperature, platforms: Platform.all)
        sensor.value = 42.6
        
        Store.shared.set(key: "temperature_units", value: "celsius")
        let chart = try self.popupChart(for: sensor)
        let sample = try XCTUnwrap(chart.latestHistorySample())
        XCTAssertEqual(chart.toolTipValue(for: sample), sensor.formattedPopupValue)
        
        // Switching temperature units should format previously recorded samples in the new unit.
        Store.shared.set(key: "temperature_units", value: "fahrenheit")
        XCTAssertEqual(chart.toolTipValue(for: sample), sensor.formattedPopupValue)
    }
}
