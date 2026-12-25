/*
 * Project. Today-HangulClock-11 for Windows
 * User: MR.LEE(leeshoon1344@gmail.com)
 * License GPLv3
 */

using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

namespace HangulClock
{
    /// <summary>Windows functions that .NET doesn't provide.</summary>
    static class Native
    {
        public const int WM_WINDOWPOSCHANGING = 0x46;
        public const int WM_MOUSEACTIVATE = 0x21;
        public const int WS_EX_TRANSPARENT = 0x20;
        public const int WS_EX_TOOLWINDOW = 0x80;
        public const int WS_EX_LAYERED = 0x80000;
        public const int WS_EX_NOACTIVATE = 0x8000000;
        public const int SWP_NOZORDER = 0x4;
        public static readonly IntPtr HWND_BOTTOM = new IntPtr(1);

        const int GWLP_HWNDPARENT = -8;
        const int ULW_ALPHA = 2;

        [StructLayout(LayoutKind.Sequential)]
        public struct WindowPos
        {
            public IntPtr Window;
            public IntPtr InsertAfter;
            public int X, Y, Width, Height;
            public int Flags;
        }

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

        [DllImport("user32.dll", EntryPoint = "SetWindowLong")]
        static extern int SetWindowLong32(IntPtr window, int index, int value);

        [DllImport("user32.dll", EntryPoint = "SetWindowLongPtr")]
        static extern IntPtr SetWindowLong64(IntPtr window, int index, IntPtr value);

        [DllImport("user32.dll")]
        static extern IntPtr MonitorFromPoint(Point point, int flags);

        [DllImport("shcore.dll")]
        static extern int GetDpiForMonitor(IntPtr monitor, int type, out uint x, out uint y);

        /// <summary>
        /// Makes the desktop the owner of a window: it then always stays above the
        /// desktop, also when the user shows the desktop with Win+D.
        /// </summary>
        public static void AttachToDesktop(IntPtr window)
        {
            IntPtr desktop = GetShellWindow();
            if (desktop == IntPtr.Zero) return;

            if (IntPtr.Size == 8) SetWindowLong64(window, GWLP_HWNDPARENT, desktop);
            else SetWindowLong32(window, GWLP_HWNDPARENT, desktop.ToInt32());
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
