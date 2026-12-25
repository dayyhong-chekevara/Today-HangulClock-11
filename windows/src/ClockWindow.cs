/*
 * Project. Today-HangulClock-11 for Windows
 * User: MR.LEE(leeshoon1344@gmail.com)
 * License GPLv3
 */

using System;
using System.Collections.Generic;
using System.Drawing;
using System.Linq;
using System.Runtime.InteropServices;
using System.Windows.Forms;

namespace HangulClock
{
    /// <summary>
    /// A transparent window on the desktop, behind all other windows. Clicks go
    /// through to the desktop.
    /// </summary>
    sealed class ClockWindow : Form
    {
        public ClockWindow()
        {
            FormBorderStyle = FormBorderStyle.None;
            ShowInTaskbar = false;
            StartPosition = FormStartPosition.Manual;
            AutoScaleMode = AutoScaleMode.None;
            Text = "Today Hangul Clock";
        }

        protected override CreateParams CreateParams
        {
            get
            {
                CreateParams parameters = base.CreateParams;
                parameters.ExStyle |= Native.WS_EX_LAYERED | Native.WS_EX_TRANSPARENT
                    | Native.WS_EX_TOOLWINDOW | Native.WS_EX_NOACTIVATE;
                return parameters;
            }
        }

        protected override bool ShowWithoutActivation
        {
            get { return true; }
        }

        protected override void OnHandleCreated(EventArgs e)
        {
            base.OnHandleCreated(e);
            Native.AttachToDesktop(Handle);
        }

        protected override void WndProc(ref Message message)
        {
            if (message.Msg == Native.WM_WINDOWPOSCHANGING)
            {
                // never in front of another window
                var position = (Native.WindowPos)message.GetLParam(typeof(Native.WindowPos));
                position.InsertAfter = Native.HWND_BOTTOM;
                position.Flags &= ~Native.SWP_NOZORDER;
                Marshal.StructureToPtr(position, message.LParam, false);
            }
            base.WndProc(ref message);
        }

        public void Draw(ClockSettings settings, Screen screen)
        {
            Rectangle area = screen.WorkingArea;
            var center = new Point(area.Left + area.Width / 2, area.Top + area.Height / 2);
            float scale = Native.ScaleAt(center) * settings.Size / 100f;

            using (Bitmap picture = ClockRenderer.Render(settings, DateTime.Now, scale, area.Size))
            {
                var position = new Point(
                    center.X - picture.Width / 2, center.Y - picture.Height / 2
                );
                Bounds = new Rectangle(position, picture.Size);
                Native.SetPicture(Handle, picture, position);
            }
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

            // the desktop owns the windows and takes them along when it restarts
            windows.RemoveAll(window => window.IsDisposed);
            while (windows.Count > screens.Length)
            {
                windows[windows.Count - 1].Dispose();
                windows.RemoveAt(windows.Count - 1);
            }
            while (windows.Count < screens.Length) windows.Add(new ClockWindow());

            for (int i = 0; i < screens.Length; i++)
            {
                windows[i].Draw(settings, screens[i]);
                if (!windows[i].Visible) windows[i].Show();
            }
        }

        /// <summary>Creates all windows again, after the desktop was restarted.</summary>
        public void Recreate()
        {
            foreach (ClockWindow window in windows) window.Dispose();
            windows.Clear();
            Update();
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
