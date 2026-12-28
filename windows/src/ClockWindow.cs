/*
 * Project. Today-HangulClock-11 for Windows
 * User: MR.LEE(leeshoon1344@gmail.com)
 * License GPLv3
 */

using System;
using System.Collections.Generic;
using System.Drawing;
using System.Linq;
using System.Windows.Forms;

namespace HangulClock
{
    /// <summary>
    /// A transparent window on the desktop, behind all other windows. Clicks go
    /// through to the desktop.
    /// </summary>
    sealed class ClockWindow : NativeWindow, IDisposable
    {
        public ClockWindow()
        {
            CreateHandle(Native.ClockWindow("Today Hangul Clock"));
        }

        public void Draw(ClockSettings settings, Screen screen)
        {
            Rectangle area = screen.WorkingArea;
            var center = new Point(area.Left + area.Width / 2, area.Top + area.Height / 2);
            float scale = Native.ScaleAt(center) * settings.Size / 100f;

            using (Bitmap picture = ClockRenderer.Render(settings, DateTime.Now, scale, area.Size))
            {
                Native.SetPicture(Handle, picture, new Point(
                    center.X - picture.Width / 2, center.Y - picture.Height / 2
                ));
            }
        }

        public void Dispose()
        {
            DestroyHandle();
        }
    }

    /// <summary>Shows the clock on every display it is enabled for.</summary>
    sealed class ClockWindows
    {
        readonly ClockSettings settings;
        readonly List<ClockWindow> windows = new List<ClockWindow>();

        public ClockWindows(ClockSettings settings)
        {
            this.settings = settings;
        }

        /// <summary>The main display comes first</summary>
        public static Screen[] Displays
        {
            get
            {
                return Screen.AllScreens
                    .OrderByDescending(screen => screen.Primary)
                    .ThenBy(screen => screen.DeviceName, StringComparer.Ordinal)
                    .ToArray();
            }
        }

        /// <summary>Matches the windows to the settings, displays, and time.</summary>
        public void Update()
        {
            Screen[] screens = ScreensWithClock();
            while (windows.Count > screens.Length)
            {
                windows[windows.Count - 1].Dispose();
                windows.RemoveAt(windows.Count - 1);
            }
            while (windows.Count < screens.Length) windows.Add(new ClockWindow());

            for (int i = 0; i < screens.Length; i++) windows[i].Draw(settings, screens[i]);
            KeepOnDesktop();
        }

        /// <summary>
        /// Windows moves the desktop, or replaces its window, when the user shows the
        /// desktop (Win+D) or the wallpaper changes. The clock has to follow.
        /// </summary>
        public void KeepOnDesktop()
        {
            Native.KeepOnDesktop(windows.Select(window => window.Handle).ToArray());
        }

        Screen[] ScreensWithClock()
        {
            if (settings.IsHidden) return new Screen[0];

            Screen[] displays = Displays;
            if (settings.DisplayMode == DisplayMode.All) return displays;

            Screen[] selected = settings.DisplayMode == DisplayMode.Main
                ? new Screen[0]
                : displays.Where(s => settings.SelectedDisplays.Contains(s.DeviceName)).ToArray();
            // the main display if none of the selected ones is connected
            return selected.Length > 0 ? selected : displays.Take(1).ToArray();
        }
    }
}
