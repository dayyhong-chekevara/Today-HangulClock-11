/*
 * Project. Today-HangulClock-11 for Windows
 * User: MR.LEE(leeshoon1344@gmail.com)
 * License GPLv3
 */

using System.Collections.Generic;

namespace HangulClock
{
    /// <summary>
    /// The letters of the clock and which of them light up at a given time.
    /// Cells are numbered row * 10 + column. The same tables as ClockFace.swift.
    /// </summary>
    static class ClockFace
    {
        public static readonly string[] Letters =
        {
            "한두세네다섯",
            "여섯일곱여덟",
            "아홉열한두시",
            "자이삼사오십",
            "정일이삼사육",
            "오오칠팔구분"
        };

        static readonly int[] Midnight = { 30, 40 };
        static readonly int[] Noon = { 40, 50 };
        const int HourUnit = 25;
        const int MinuteUnit = 55;
        const int Ten = 35;

        // index 0 is twelve o'clock
        static readonly int[][] Hours =
        {
            new[] { 22, 24 },
            new[] { 0 },
            new[] { 1 },
            new[] { 2 },
            new[] { 3 },
            new[] { 4, 5 },
            new[] { 10, 11 },
            new[] { 12, 13 },
            new[] { 14, 15 },
            new[] { 20, 21 },
            new[] { 22 },
            new[] { 22, 23 }
        };

        // what comes before "십", index 1 is just "십"
        static readonly int[][] Tens =
        {
            new int[0],
            new int[0],
            new[] { 31 },
            new[] { 32 },
            new[] { 33 },
            new[] { 34 }
        };

        static readonly int[][] Ones =
        {
            new int[0],
            new[] { 41 },
            new[] { 42 },
            new[] { 43 },
            new[] { 44 },
            new[] { 51 },
            new[] { 45 },
            new[] { 52 },
            new[] { 53 },
            new[] { 54 }
        };

        public static HashSet<int> LitCells(int hour, int minute)
        {
            if (minute == 0 && hour == 0) return new HashSet<int>(Midnight);
            if (minute == 0 && hour == 12) return new HashSet<int>(Noon);

            var lit = new HashSet<int>(Hours[hour % 12]);
            lit.Add(HourUnit);
            if (minute > 0)
            {
                lit.UnionWith(Tens[minute / 10]);
                lit.UnionWith(Ones[minute % 10]);
                lit.Add(MinuteUnit);
                if (minute >= 10) lit.Add(Ten);
            }
            return lit;
        }
    }
}
