//
//  Clock.swift
//  Tests
//
//  Copyright © 2026 Serhiy Mytrovtsiy. All rights reserved.
//

import XCTest
import Cocoa
import Kit

@testable import Clock

class ClockTests: XCTestCase {
    private func tableRows(in view: NSView) -> [NSTextField] {
        var rows: [NSTextField] = []
        if let table = view as? NSTableView {
            table.reloadData()
            for row in 0..<table.numberOfRows {
                if let cell = table.view(atColumn: 0, row: row, makeIfNecessary: true) as? NSTableCellView {
                    rows.append(contentsOf: cell.subviews.compactMap { $0 as? NSTextField })
                }
            }
            return rows
        }
        view.subviews.forEach { rows.append(contentsOf: self.tableRows(in: $0)) }
        return rows
    }
    
    func testWidgetValuesUseClockIDAndNameLabel() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let local = Clock_t(id: "clock-local", name: "Local time", format: "HH:mm", tz: "0", value: now)
        let utc = Clock_t(id: "clock-utc", name: "Clock 2", format: "HH:mm", tz: "0", value: now)
        let tokyo = Clock_t(id: "clock-tokyo", name: "Clock 2", format: "HH:mm", tz: "9", value: now)
        let disabled = Clock_t(id: "clock-off", enabled: false, name: "Hidden", format: "HH:mm", tz: "1", value: now)
        
        let values = Clock.widgetValues(from: [local, utc, tokyo, disabled])
        
        XCTAssertEqual(values.count, 3)
        XCTAssertEqual(values.map(\.key), ["clock-local", "clock-utc", "clock-tokyo"])
        XCTAssertEqual(values.map(\.label), ["Local time", "Clock 2", "Clock 2"])
        XCTAssertEqual(values.map(\.value), [local.formatted(), utc.formatted(), tokyo.formatted()])
        XCTAssertNotEqual(values[1].value, values[2].value)
    }
    
    func testStackWidgetKeepsClocksWithDuplicateNamesSeparateAndUpdatesLabel() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let local = Clock_t(id: "clock-local", name: "Local time", format: "HH:mm", tz: "0", value: now)
        let utc = Clock_t(id: "clock-utc", name: "Clock 2", format: "HH:mm", tz: "0", value: now)
        let tokyo = Clock_t(id: "clock-tokyo", name: "Clock 2", format: "HH:mm", tz: "9", value: now)
        
        let widget = StackWidget(title: "Clock", config: nil)
        let settingsView = widget.settings()
        
        widget.setValues(Clock.widgetValues(from: [local, utc, tokyo]))
        let initialFlush = self.expectation(description: "Initial StackWidget update")
        DispatchQueue.main.async { initialFlush.fulfill() }
        self.wait(for: [initialFlush], timeout: 1.0)
        
        let initialRows = self.tableRows(in: settingsView)
        XCTAssertEqual(initialRows.count, 3)
        XCTAssertEqual(initialRows.compactMap { $0.identifier?.rawValue }, ["clock-local", "clock-utc", "clock-tokyo"])
        XCTAssertEqual(initialRows.map(\.stringValue), ["Local time", "Clock 2", "Clock 2"])
        
        var renamed = tokyo
        renamed.name = "Tokyo"
        widget.setValues(Clock.widgetValues(from: [local, utc, renamed]))
        let renameFlush = self.expectation(description: "Rename StackWidget update")
        DispatchQueue.main.async { renameFlush.fulfill() }
        self.wait(for: [renameFlush], timeout: 1.0)
        
        let updatedRows = self.tableRows(in: settingsView)
        XCTAssertEqual(updatedRows.count, 3)
        XCTAssertEqual(updatedRows.compactMap { $0.identifier?.rawValue }, ["clock-local", "clock-utc", "clock-tokyo"])
        XCTAssertEqual(updatedRows.map(\.stringValue), ["Local time", "Clock 2", "Tokyo"])
    }
    
    func testDefaultClockNameSkipsExistingNames() {
        let prefix = localizedString("Clock")
        let local = Clock_t(id: "1", name: localizedString("Local time"), format: "HH:mm", tz: "local")
        
        XCTAssertEqual(Settings.defaultClockName(existing: []), "\(prefix) 1")
        XCTAssertEqual(Settings.defaultClockName(existing: [local]), "\(prefix) 1")
        
        let clock1 = Clock_t(id: "2", name: "\(prefix) 1", format: "HH:mm", tz: "local")
        XCTAssertEqual(Settings.defaultClockName(existing: [local, clock1]), "\(prefix) 2")
        
        let clock2 = Clock_t(id: "3", name: "\(prefix) 2", format: "HH:mm", tz: "local")
        XCTAssertEqual(Settings.defaultClockName(existing: [local, clock2]), "\(prefix) 1")
        XCTAssertEqual(Settings.defaultClockName(existing: [local, clock1, clock2]), "\(prefix) 3")
    }
}
