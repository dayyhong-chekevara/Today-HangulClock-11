/*
 * Project. Today-HangulClock-11 for Windows
 * User: MR.LEE(leeshoon1344@gmail.com)
 * License GPLv3
 */

using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
using System.Windows.Forms;

namespace HangulClock
{
    /// <summary>Windows functions that .NET doesn't provide.</summary>
    static class Native
    {
        const int WS_POPUP = unchecked((int)0x80000000);
        const int WS_EX_TRANSPARENT = 0x20;
        const int WS_EX_TOOLWINDOW = 0x80;
        const int WS_EX_LAYERED = 0x80000;
        const int WS_EX_NOACTIVATE = 0x8000000;
        const int GW_HWNDPREV = 3;
        const int SWP_NOSIZE = 0x1;
        const int SWP_NOMOVE = 0x2;
        const int SWP_NOZORDER = 0x4;
        const int SWP_NOACTIVATE = 0x10;
        const int SWP_SHOWWINDOW = 0x40;
        const int ULW_ALPHA = 2;

        [StructLayout(LayoutKind.Sequential, Pack = 1)]
        struct BlendFunction
        {
            public byte Operation, Flags, SourceAlpha, AlphaFormat;
        }

        [DllImport("user32.dll")]
        static extern IntPtr GetDC(IntPtr window);

        [DllImport("user32.dll")]
        static extern int ReleaseDC(IntPtr window, IntPtr dc);

        [DllImport("gdi32.dll")]
        static extern IntPtr CreateCompatibleDC(IntPtr dc);

        [DllImport("gdi32.dll")]
        static extern bool DeleteDC(IntPtr dc);

        [DllImport("gdi32.dll")]
        static extern IntPtr SelectObject(IntPtr dc, IntPtr item);

        [DllImport("gdi32.dll")]
        static extern bool DeleteObject(IntPtr item);

        [DllImport("user32.dll", SetLastError = true)]
        static extern bool UpdateLayeredWindow(
            IntPtr window, IntPtr screenDC, ref Point position, ref Size size,
            IntPtr sourceDC, ref Point source, int colorKey, ref BlendFunction blend, int flags);

        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        public static extern int RegisterWindowMessage(string name);

        [DllImport("user32.dll")]
        static extern IntPtr GetShellWindow();

        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        static extern IntPtr FindWindowEx(
            IntPtr parent, IntPtr previous, string className, string title);

        [DllImport("user32.dll")]
        static extern IntPtr GetWindow(IntPtr window, int relation);

        [DllImport("user32.dll")]
        static extern bool SetWindowPos(
            IntPtr window, IntPtr insertAfter, int x, int y, int width, int height, int flags);

        [DllImport("user32.dll")]
        static extern IntPtr MonitorFromPoint(Point point, int flags);

        [DllImport("shcore.dll")]
        static extern int GetDpiForMonitor(IntPtr monitor, int type, out uint x, out uint y);

        /// <summary>
        /// The window with the desktop icons. It is the shell window, or another one
        /// after Windows has animated the wallpaper.
        /// </summary>
        public static IntPtr FindDesktop()
        {
            const string icons = "SHELLDLL_DefView";
            IntPtr shell = GetShellWindow();
            if (shell != IntPtr.Zero
                && FindWindowEx(shell, IntPtr.Zero, icons, null) != IntPtr.Zero)
            {
                return shell;
            }

            IntPtr worker = IntPtr.Zero;
            do
            {
                worker = FindWindowEx(IntPtr.Zero, worker, "WorkerW", null);
                if (worker != IntPtr.Zero
                    && FindWindowEx(worker, IntPtr.Zero, icons, null) != IntPtr.Zero)
                {
                    return worker;
                }
            } while (worker != IntPtr.Zero);
            return shell;
        }

        /// <summary>
        /// For a transparent window that clicks go through. The desktop owns it, so it
        /// comes along when the user shows the desktop with Win+D.
        /// </summary>
        public static CreateParams DesktopWindow(string title, IntPtr desktop)
        {
            return new CreateParams
            {
                Caption = title,
                Parent = desktop,
                Style = WS_POPUP,
                ExStyle = WS_EX_LAYERED | WS_EX_TRANSPARENT | WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE
            };
        }

        /// <summary>Shows a window right in front of the desktop, behind everything else.</summary>
        public static void ShowInFrontOf(IntPtr desktop, IntPtr window)
        {
            int flags = SWP_NOSIZE | SWP_NOMOVE | SWP_NOACTIVATE | SWP_SHOWWINDOW;
            IntPtr inFront = GetWindow(desktop, GW_HWNDPREV);
            if (inFront == window) flags |= SWP_NOZORDER;
            SetWindowPos(window, inFront, 0, 0, 0, 0, flags);
        }

        /// <summary>Shows a picture with transparency as the content of a layered window.</summary>
        public static void SetPicture(IntPtr window, Bitmap picture, Point position)
        {
            IntPtr screenDC = GetDC(IntPtr.Zero);
            IntPtr sourceDC = CreateCompatibleDC(screenDC);
            IntPtr bitmap = picture.GetHbitmap(Color.FromArgb(0));
            IntPtr previous = SelectObject(sourceDC, bitmap);
            try
            {
                Size size = picture.Size;
                Point source = Point.Empty;
                var blend = new BlendFunction { SourceAlpha = 255, AlphaFormat = 1 };
                UpdateLayeredWindow(
                    window, screenDC, ref position, ref size,
                    sourceDC, ref source, 0, ref blend, ULW_ALPHA
                );
            }
            finally
            {
                SelectObject(sourceDC, previous);
                DeleteObject(bitmap);
                DeleteDC(sourceDC);
                ReleaseDC(IntPtr.Zero, screenDC);
            }
        }

        /// <summary>The display scaling at a point of the desktop, 1 is 100%</summary>
        public static float ScaleAt(Point point)
        {
            try
            {
                uint x, y;
                const int nearest = 2;
                if (GetDpiForMonitor(MonitorFromPoint(point, nearest), 0, out x, out y) == 0)
                {
                    return x / 96f;
                }
            }
            catch (DllNotFoundException)
            {
                // older than Windows 8.1
            }
            using (Graphics graphics = Graphics.FromHwnd(IntPtr.Zero)) return graphics.DpiX / 96f;
        }
    }

    static class UserInfo
    {
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        struct UserInfo10
        {
            public string Name, Comment, UserComment, FullName;
        }

        [DllImport("netapi32.dll", CharSet = CharSet.Unicode)]
        static extern int NetUserGetInfo(string server, string user, int level, out IntPtr buffer);

        [DllImport("netapi32.dll")]
        static extern int NetApiBufferFree(IntPtr buffer);

        static string fullName;

        /// <summary>The user's real name, or the account name if there is none</summary>
        public static string FullName
        {
            get
            {
                if (fullName == null) fullName = FindFullName();
                return fullName;
            }
        }

        static string FindFullName()
        {
            IntPtr buffer = IntPtr.Zero;
            try
            {
                if (NetUserGetInfo(null, Environment.UserName, 10, out buffer) == 0)
                {
                    var info = (UserInfo10)Marshal.PtrToStructure(buffer, typeof(UserInfo10));
                    if (!string.IsNullOrWhiteSpace(info.FullName)) return info.FullName.Trim();
                }
            }
            catch (DllNotFoundException)
            {
                // not on Windows (tests)
            }
            finally
            {
                if (buffer != IntPtr.Zero) NetApiBufferFree(buffer);
            }
            return Environment.UserName;
        }
    }
}
