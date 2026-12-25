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
    /// "check order" makes sure that the running clock is right in front of the desktop,
    /// "check running FOLDER" looks at the clock of the running app on the screen.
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

        static int failures;

        [STAThread]
        static int Main(string[] arguments)
        {
            switch (arguments[0])
            {
                case "times": Times(); break;
                case "drawing": Drawing(arguments[1]); break;
                case "dialogs": Dialogs(arguments[1]); break;
                case "running": Running(arguments[1]); break;
                case "order": Order(); break;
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
