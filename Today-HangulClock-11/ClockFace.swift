/**
 * Project. Today-HangulClock-11
 * User: MR.LEE(leeshoon1344@gmail.com)
 * Based on uebersicht
 * License GPLv3
 * Original Copyright (c) 2013 Felix Hageloh.
 */

import Foundation

/// The letters of the clock and which of them light up at a given time.
enum ClockFace {
    struct Cell: Hashable {
        let row: Int
        let column: Int

        init(_ row: Int, _ column: Int) {
            self.row = row
            self.column = column
        }
    }

    static let letters: [[String]] = [
        ["한", "두", "세", "네", "다", "섯"],
        ["여", "섯", "일", "곱", "여", "덟"],
        ["아", "홉", "열", "한", "두", "시"],
        ["자", "이", "삼", "사", "오", "십"],
        ["정", "일", "이", "삼", "사", "육"],
        ["오", "오", "칠", "팔", "구", "분"]
    ]

    private static let midnight = [Cell(3, 0), Cell(4, 0)]
    private static let noon = [Cell(4, 0), Cell(5, 0)]
    private static let hourUnit = Cell(2, 5)
    private static let minuteUnit = Cell(5, 5)
    private static let ten = Cell(3, 5)

    /// Index 0 is twelve o'clock
    private static let hours: [[Cell]] = [
        [Cell(2, 2), Cell(2, 4)],
        [Cell(0, 0)],
        [Cell(0, 1)],
        [Cell(0, 2)],
        [Cell(0, 3)],
        [Cell(0, 4), Cell(0, 5)],
        [Cell(1, 0), Cell(1, 1)],
        [Cell(1, 2), Cell(1, 3)],
        [Cell(1, 4), Cell(1, 5)],
        [Cell(2, 0), Cell(2, 1)],
        [Cell(2, 2)],
        [Cell(2, 2), Cell(2, 3)]
    ]

    /// What comes before "십", index 1 is just "십"
    private static let tens: [[Cell]] = [
        [], [], [Cell(3, 1)], [Cell(3, 2)], [Cell(3, 3)], [Cell(3, 4)]
    ]

    private static let ones: [[Cell]] = [
        [],
        [Cell(4, 1)],
        [Cell(4, 2)],
        [Cell(4, 3)],
        [Cell(4, 4)],
        [Cell(5, 1)],
        [Cell(4, 5)],
        [Cell(5, 2)],
        [Cell(5, 3)],
        [Cell(5, 4)]
    ]

    static func litCells(hour: Int, minute: Int) -> Set<Cell> {
        if minute == 0 && hour == 0 { return Set(midnight) }
        if minute == 0 && hour == 12 { return Set(noon) }

        var lit = Set(hours[hour % 12])
        lit.insert(hourUnit)

        if minute > 0 {
            lit.formUnion(tens[minute / 10])
            lit.formUnion(ones[minute % 10])
            lit.insert(minuteUnit)
            if minute >= 10 {
                lit.insert(ten)
            }
        }
        return lit
    }
}
