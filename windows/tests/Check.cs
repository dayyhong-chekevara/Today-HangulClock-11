using System;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using System.Windows.Forms;

namespace HangulClock
{
    /// <summary>
    /// Checks the clock. "check drawing FOLDER" draws it with many settings and
    /// "check times" lists the lit cells of every minute, both without the app.
    /// "check dialogs FOLDER" takes pictures of the windows in both languages.
    /// "check order" makes sure that the running clock is right in front of the desktop.
    /// "check clicks" clicks on the desktop beside a window, the clock must stay behind it.
    /// "check showdesktop FOLDER" presses Win+D twice, the clock must stay on the desktop.
    /// "check animate" changes the desktop like an animated change of the wallpaper does.
    /// </summary>
    static class Check
    {
        [StructLayout(LayoutKind.Sequential)]
        struct Rect { public int Left, Top, Right, Bottom; }

        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        static extern IntPtr FindWindow(string className, string title);

        [DllImport("user32.dll")]
        static extern bool GetWindowRect(IntPtr window, out Rect rect);

        [DllImport("user32.dll")]
        static extern bool IsWindowVisible(IntPtr window);

        [DllImport("user32.dll")]
        static extern bool SetProcessDPIAware();

        delegate bool WindowCallback(IntPtr window, IntPtr parameter);

        [DllImport("user32.dll")]
        static extern bool EnumWindows(WindowCallback callback, IntPtr parameter);

        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        static extern int GetClassName(IntPtr window, StringBuilder name, int length);

        [DllImport("user32.dll")]
        static extern IntPtr WindowFromPoint(Point point);

        [DllImport("user32.dll")]
        static extern IntPtr GetAncestor(IntPtr window, int kind);

        [DllImport("user32.dll")]
        static extern IntPtr GetForegroundWindow();

        [DllImport("user32.dll")]
        static extern bool SetCursorPos(int x, int y);

        [DllImport("user32.dll")]
        static extern void mouse_event(int flags, int x, int y, int data, IntPtr extra);

        [DllImport("user32.dll")]
        static extern void keybd_event(byte key, byte scan, int flags, IntPtr extra);

        static int failures;

        [STAThread]
        static int Main(string[] arguments)
        {
            switch (arguments[0])
            {
                case "times": Times(); break;
                case "drawing": Drawing(arguments[1]); break;
                case "dialogs": Dialogs(arguments[1]); break;
                case "showdesktop": ShowDesktop(arguments[1]); break;
                case "order": Order(); break;
                case "clicks": Clicks(); break;
                case "animate": Animate(); break;
            }
            return failures == 0 ? 0 : 1;
        }

        static void Fail(string reason)
        {
            failures++;
            Console.WriteLine("::error::" + reason);
        }

        static void Times()
        {
            for (int minute = 0; minute < 24 * 60; minute++)
            {
                Console.WriteLine("{0}:{1} {2}", minute / 60, minute % 60, string.Join(
                    ",", ClockFace.LitCells(minute / 60, minute % 60).OrderBy(cell => cell)
                ));
            }
        }

        static void Drawing(string folder)
        {
            Console.WriteLine("font " + ClockRenderer.Family.Name);
            Directory.CreateDirectory(folder);
            var available = new Size(1920, 1040);
            foreach (ClockTheme theme in Enum.GetValues(typeof(ClockTheme)))
            foreach (int size in ClockSettings.Sizes)
            foreach (MessagePosition position in Enum.GetValues(typeof(MessagePosition)))
            foreach (string message in new[] { "", "Hello\\nWorld", "-" })
            {
                var settings = new ClockSettings(false)
                {
                    Theme = theme, Size = size, MessagePosition = position,
                    CustomMessage = message, ShowsMessage = message != "-"
                };
                string name = string.Format(
                    "{0}-{1}-{2}-{3}", theme, size, position,
                    message == "" ? "default" : message == "-" ? "none" : "custom"
                ).ToLowerInvariant();
                using (Bitmap picture = ClockRenderer.Render(
                    settings, new DateTime(2026, 12, 25, 12, 52, 0), size / 100f, available))
                {
                    picture.Save(Path.Combine(folder, name + ".png"));
                    Rectangle ink = Ink(picture);
                    if (ink.IsEmpty) Fail(name + ": nothing is drawn");
                    else if (ink.Left == 0 || ink.Top == 0
                        || ink.Right == picture.Width || ink.Bottom == picture.Height)
                    {
                        Fail(name + ": cut off");
                    }
                    if (theme == ClockTheme.White && size == 100)
                    {
                        Console.WriteLine("{0}: {1}, drawn {2}", name, picture.Size, ink);
                    }
                }
            }
        }

        static void Dialogs(string folder)
        {
            Directory.CreateDirectory(folder);
            Application.EnableVisualStyles();
            foreach (AppLanguage language in Enum.GetValues(typeof(AppLanguage)))
            {
                var settings = new ClockSettings(false) { Language = language };
                foreach (Form form in new Form[] { new SettingsForm(settings), new AboutForm(settings) })
                {
                    form.Show();
                    Application.DoEvents();
                    using (var picture = new Bitmap(form.Width, form.Height))
                    {
                        form.DrawToBitmap(picture, new Rectangle(Point.Empty, form.Size));
                        string name = form.GetType().Name + "-" + language;
                        picture.Save(Path.Combine(folder, name + ".png"));
                        Console.WriteLine("{0}: \"{1}\" {2}", name, form.Text, form.Size);
                        if (form.Width < 200 || form.Height < 150) Fail(name + " is too small");
                    }
                    form.Close();
                }
            }
        }

        static Rectangle Ink(Bitmap picture)
        {
            int left = picture.Width, top = picture.Height, right = -1, bottom = -1;
            for (int y = 0; y < picture.Height; y++)
            {
                for (int x = 0; x < picture.Width; x++)
                {
                    if (picture.GetPixel(x, y).A < 13) continue;
                    left = Math.Min(left, x);
                    right = Math.Max(right, x);
                    top = Math.Min(top, y);
                    bottom = Math.Max(bottom, y);
                }
            }
            return right < 0 ? Rectangle.Empty : Rectangle.FromLTRB(left, top, right + 1, bottom + 1);
        }

        static void Order()
        {
            IntPtr clock = FindWindow(null, "Today Hangul Clock");
            IntPtr desktop = Native.FindDesktop();
            IntPtr inFrontOfDesktop = IntPtr.Zero;
            IntPtr previous = IntPtr.Zero;
            EnumWindows((window, parameter) =>
            {
                Rect place;
                if (!IsWindowVisible(window) || !GetWindowRect(window, out place)) return true;

                if (window == desktop) inFrontOfDesktop = previous;
                previous = window;
                var name = new StringBuilder(200);
                GetClassName(window, name, name.Capacity);
                Console.WriteLine(
                    "  {0} {1},{2} {3}x{4}{5}", name, place.Left, place.Top,
                    place.Right - place.Left, place.Bottom - place.Top,
                    window == clock ? " <- clock" : window == desktop ? " <- desktop" : ""
                );
                return true;
            }, IntPtr.Zero);
            if (clock == IntPtr.Zero) Fail("no clock window");
            else if (inFrontOfDesktop != clock) Fail("the clock isn't right in front of the desktop");
        }

        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        static extern IntPtr SendMessage(IntPtr window, int message, IntPtr wide, IntPtr parameter);

        /// <summary>
        /// Before Windows 11 24H2, this moves the icons to another window than the shell's.
        /// </summary>
        static void Animate()
        {
            Console.WriteLine("desktop window before: " + NameOf(Native.FindDesktop()));
            SendMessage(FindWindow("Progman", null), 0x52C, new IntPtr(0xD), new IntPtr(1));
            Wait(1500, null);
            Console.WriteLine("desktop window after: " + NameOf(Native.FindDesktop()));
        }

        static string NameOf(IntPtr window)
        {
            var name = new StringBuilder(200);
            GetClassName(window, name, name.Capacity);
            return name.ToString();
        }

        /// <summary>True if the first window is in front of the second one</summary>
        static bool IsInFront(IntPtr first, IntPtr second)
        {
            IntPtr front = IntPtr.Zero;
            EnumWindows((window, parameter) =>
            {
                if (window != first && window != second) return true;
                front = window;
                return false;
            }, IntPtr.Zero);
            return front == first;
        }

        static void Click(Point place)
        {
            SetCursorPos(place.X, place.Y);
            mouse_event(0x2, 0, 0, 0, IntPtr.Zero);
            mouse_event(0x4, 0, 0, 0, IntPtr.Zero);
        }

        /// <summary>A place where a click hits the desktop</summary>
        static Point? FreePlace(IntPtr desktop)
        {
            Rectangle screen = Screen.PrimaryScreen.WorkingArea;
            for (int x = screen.Right - 8; x > screen.Left; x -= 12)
            {
                for (int y = screen.Bottom - 8; y > screen.Top; y -= 12)
                {
                    var place = new Point(x, y);
                    if (GetAncestor(WindowFromPoint(place), 2) == desktop) return place;
                }
            }
            return null;
        }

        static void Clicks()
        {
            IntPtr clock = FindWindow(null, "Today Hangul Clock");
            using (Form other = OtherApp())
            {
                for (int round = 1; round <= 5; round++)
                {
                    Use(other);
                    bool started = GetForegroundWindow() == other.Handle;
                    bool wasBehind = IsInFront(other.Handle, clock);

                    IntPtr desktop = Native.FindDesktop();
                    Point? place = FreePlace(desktop);
                    if (place == null) { Fail("no free place on the desktop"); return; }
                    Click(place.Value);
                    int wrong = 0;
                    Wait(1500, () => { if (IsInFront(clock, other.Handle)) wrong++; });
                    IntPtr active = GetForegroundWindow();
                    Console.WriteLine(
                        "click {0} at {1}: window was active {2}, clock was behind {3}, "
                            + "now active {4}, clock in front {5} (seen {6} times)",
                        round, place, started, wasBehind, NameOf(active),
                        IsInFront(clock, other.Handle), wrong
                    );
                    if (!started || active != desktop) Fail("the clicks didn't work");
                    if (wrong > 0 || !wasBehind) Fail("a click raises the clock over other windows");
                    if (IsInFront(desktop, clock)) Fail("the clock went behind the desktop");
                }
            }
        }

        /// <summary>A normal window over the clock</summary>
        static Form OtherApp()
        {
            SetProcessDPIAware();
            Rectangle screen = Screen.PrimaryScreen.WorkingArea;
            var form = new Form
            {
                Text = "Other app", StartPosition = FormStartPosition.Manual,
                Bounds = new Rectangle(
                    screen.Left + 100, screen.Top + 100, screen.Width / 2, screen.Height / 2)
            };
            form.Show();
            return form;
        }

        /// <summary>Puts a window in front of the others and clicks on it</summary>
        static void Use(Form form)
        {
            form.TopMost = true;
            form.TopMost = false;
            Click(new Point(form.Left + form.Width / 2, form.Top + form.Height / 2));
            Wait(1200, null);
        }

        static void ShowDesktop(string folder)
        {
            IntPtr clock = FindWindow(null, "Today Hangul Clock");
            using (Form other = OtherApp())
            {
                Use(other);
                PressWinD();
                Wait(2000, null);
                Console.WriteLine("Win+D: active " + NameOf(GetForegroundWindow()));
                if (other.WindowState != FormWindowState.Minimized
                    && IsInFront(other.Handle, Native.FindDesktop()))
                {
                    Fail("Win+D didn't show the desktop");
                }
                Order();
                Running(folder);

                PressWinD();
                Wait(2000, null);
                Console.WriteLine("Win+D again: active " + NameOf(GetForegroundWindow()));
                Order();
                if (!IsInFront(other.Handle, clock)) Fail("the clock is over other windows");
            }
        }

        static void PressWinD()
        {
            const byte windows = 0x5B, d = 0x44;
            const int up = 2;
            keybd_event(windows, 0, 0, IntPtr.Zero);
            keybd_event(d, 0, 0, IntPtr.Zero);
            keybd_event(d, 0, up, IntPtr.Zero);
            keybd_event(windows, 0, up, IntPtr.Zero);
        }

        static void Wait(int milliseconds, Action look)
        {
            DateTime end = DateTime.UtcNow.AddMilliseconds(milliseconds);
            while (DateTime.UtcNow < end)
            {
                Application.DoEvents();
                if (look != null) look();
                System.Threading.Thread.Sleep(5);
            }
        }

        static void Running(string folder)
        {
            Directory.CreateDirectory(folder);
            SetProcessDPIAware();
            IntPtr window = FindWindow(null, "Today Hangul Clock");
            Rect rect;
            if (window == IntPtr.Zero || !GetWindowRect(window, out rect))
            {
                Fail("no clock window");
                return;
            }
            if (!IsWindowVisible(window)) Fail("the clock is hidden");

            Rectangle bounds = Rectangle.FromLTRB(rect.Left, rect.Top, rect.Right, rect.Bottom);
            Rectangle screen = Screen.PrimaryScreen.Bounds;
            Console.WriteLine("screen {0}, clock {1}", screen, bounds);
            using (var picture = new Bitmap(screen.Width, screen.Height))
            using (Graphics graphics = Graphics.FromImage(picture))
            {
                graphics.CopyFromScreen(screen.Location, Point.Empty, screen.Size);
                picture.Save(Path.Combine(folder, "desktop.png"));

                // the bar of the top left corner is always solid white by default
                int white = 0;
                for (int y = bounds.Top; y < bounds.Bottom; y++)
                {
                    for (int x = bounds.Left; x < bounds.Right; x++)
                    {
                        if (picture.GetPixel(x, y).ToArgb() == Color.White.ToArgb()) white++;
                    }
                }
                Console.WriteLine("white pixels {0}", white);
                if (white < 2000) Fail("the clock isn't visible on the desktop");
            }
        }
    }
}
