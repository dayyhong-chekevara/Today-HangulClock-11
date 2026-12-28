/*
 * Project. Today-HangulClock-11 for Windows
 * User: MR.LEE(leeshoon1344@gmail.com)
 * License GPLv3
 */

using System;
using System.Drawing;
using System.Reflection;
using System.Windows.Forms;
using Microsoft.Win32;

namespace HangulClock
{
    /// <summary>The icon in the notification area with its menu, and the clock itself.</summary>
    sealed class TrayApp : ApplicationContext
    {
        /// <summary>Hears about restarts of the desktop (Explorer).</summary>
        sealed class DesktopListener : NativeWindow
        {
            readonly int desktopCreated = Native.RegisterWindowMessage("TaskbarCreated");
            readonly Action restarted;

            public DesktopListener(Action restarted)
            {
                this.restarted = restarted;
                CreateHandle(new CreateParams());
            }

            protected override void WndProc(ref Message message)
            {
                base.WndProc(ref message);
                if (message.Msg == desktopCreated) restarted();
            }
        }

        readonly ClockSettings settings = new ClockSettings(true);
        readonly ClockWindows clocks;
        readonly NotifyIcon icon = new NotifyIcon();
        readonly ContextMenuStrip menu = new ContextMenuStrip();
        readonly Timer minuteTimer = new Timer();
        readonly DesktopListener desktopListener;
        readonly Timer orderTimer = new Timer { Interval = 100 };
        readonly Native.WindowEvent activeWindowChanged;
        readonly IntPtr activeWindowHook;
        int orderChecks;
        SettingsForm settingsForm;
        AboutForm aboutForm;

        public TrayApp()
        {
            clocks = new ClockWindows(settings);
            settings.Changed += (sender, e) => clocks.Update();
            desktopListener = new DesktopListener(clocks.Update);

            menu.Opening += (sender, e) =>
            {
                BuildMenu();
                e.Cancel = false;
            };
            icon.Icon = Program.Icon(SystemInformation.SmallIconSize);
            icon.Text = "Today Hangul Clock";
            icon.ContextMenuStrip = menu;
            icon.MouseUp += (sender, e) =>
            {
                if (e.Button == MouseButtons.Left) ShowMenu();
            };
            icon.Visible = true;

            minuteTimer.Tick += (sender, e) => Refresh();
            orderTimer.Tick += (sender, e) =>
            {
                clocks.KeepOnDesktop();
                if (--orderChecks <= 0) orderTimer.Stop();
            };
            activeWindowChanged = (hook, kind, window, item, child, thread, time) =>
            {
                // Not at once: a click raises the desktop for a moment, and the clock
                // must not follow it over other windows. Win+D takes some time.
                orderChecks = 8;
                orderTimer.Stop();
                orderTimer.Start();
            };
            activeWindowHook = Native.WhenActiveWindowChanges(activeWindowChanged);
            SystemEvents.DisplaySettingsChanged += SystemChanged;
            SystemEvents.TimeChanged += SystemChanged;
            SystemEvents.PowerModeChanged += SystemChanged;
            SystemEvents.UserPreferenceChanged += PreferenceChanged;
            Refresh();
        }

        /// <summary>Draws the clock now and at the start of the next minute.</summary>
        void Refresh()
        {
            clocks.Update();

            DateTime now = DateTime.Now;
            minuteTimer.Stop();
            minuteTimer.Interval = 60000 - (now.Second * 1000 + now.Millisecond) + 20;
            minuteTimer.Start();
        }

        void SystemChanged(object sender, EventArgs e)
        {
            Refresh();
        }

        void PreferenceChanged(object sender, UserPreferenceChangedEventArgs e)
        {
            // also sent when the taskbar changes its size or place
            if (e.Category == UserPreferenceCategory.Desktop) Refresh();
        }

        protected override void ExitThreadCore()
        {
            SystemEvents.DisplaySettingsChanged -= SystemChanged;
            SystemEvents.TimeChanged -= SystemChanged;
            SystemEvents.PowerModeChanged -= SystemChanged;
            SystemEvents.UserPreferenceChanged -= PreferenceChanged;
            Native.UnhookWinEvent(activeWindowHook);
            orderTimer.Dispose();
            minuteTimer.Dispose();
            // otherwise it stays until the mouse moves over it
            icon.Visible = false;
            icon.Dispose();
            desktopListener.DestroyHandle();
            base.ExitThreadCore();
        }

        // MARK: menu

        /// <summary>Opens the menu like a right click does, there is no public way.</summary>
        void ShowMenu()
        {
            MethodInfo show = typeof(NotifyIcon).GetMethod(
                "ShowContextMenu", BindingFlags.Instance | BindingFlags.NonPublic
            );
            if (show != null) show.Invoke(icon, null);
        }

        void BuildMenu()
        {
            menu.Items.Clear();
            Add(menu.Items, "Today Hangul Clock", false, ShowAbout);
            menu.Items.Add(new ToolStripSeparator());

            AddHeader(menu.Items, settings.Text("시계 테마", "Clock Theme"));
            AddTheme(ClockTheme.Black, settings.Text("블랙 한글시계", "Black"));
            AddTheme(ClockTheme.White, settings.Text("화이트 한글시계", "White"));
            Add(
                menu.Items, settings.Text("시계 숨기기", "Hide Clock"), settings.IsHidden,
                () => settings.IsHidden = !settings.IsHidden
            );
            menu.Items.Add(new ToolStripSeparator());

            AddSizes(AddSubmenu(settings.Text("시계 크기", "Clock Size")));
            AddMessage(AddSubmenu(settings.Text("문구", "Message")));
            AddDisplays(AddSubmenu(settings.Text("디스플레이", "Displays")));
            menu.Items.Add(new ToolStripSeparator());

            Add(menu.Items, settings.Text("환경설정...", "Settings..."), false, ShowSettings);
            menu.Items.Add(new ToolStripSeparator());
            Add(menu.Items, settings.Text("끝내기", "Quit"), false, ExitThread);
        }

        void AddTheme(ClockTheme theme, string title)
        {
            Add(menu.Items, title, !settings.IsHidden && settings.Theme == theme, () =>
            {
                settings.Theme = theme;
                settings.IsHidden = false;
            });
        }

        void AddSizes(ToolStripItemCollection items)
        {
            foreach (int size in ClockSettings.Sizes)
            {
                int choice = size;
                Add(items, choice + "%", settings.Size == choice, () => settings.Size = choice);
            }
        }

        void AddMessage(ToolStripItemCollection items)
        {
            foreach (MessagePosition position in Enum.GetValues(typeof(MessagePosition)))
            {
                MessagePosition choice = position;
                Add(
                    items, PositionTitle(settings, choice),
                    settings.ShowsMessage && settings.MessagePosition == choice,
                    () =>
                    {
                        settings.MessagePosition = choice;
                        settings.ShowsMessage = true;
                    }
                );
            }
            Add(
                items, settings.Text("사용 안 함", "Off"), !settings.ShowsMessage,
                () => settings.ShowsMessage = false
            );
            items.Add(new ToolStripSeparator());
            Add(items, settings.Text("문구 바꾸기...", "Edit Message..."), false, ShowSettings);
        }

        void AddDisplays(ToolStripItemCollection items)
        {
            Add(
                items, settings.Text("모든 디스플레이", "All Displays"),
                settings.DisplayMode == DisplayMode.All,
                () => settings.DisplayMode = DisplayMode.All
            );
            Add(
                items, settings.Text("메인 디스플레이만", "Main Display Only"),
                settings.DisplayMode == DisplayMode.Main,
                () => settings.DisplayMode = DisplayMode.Main
            );

            Screen[] displays = ClockWindows.Displays;
            if (displays.Length < 2) return;

            items.Add(new ToolStripSeparator());
            for (int i = 0; i < displays.Length; i++)
            {
                string name = displays[i].DeviceName;
                string title = string.Format(
                    "{0} {1} ({2} x {3})", settings.Text("디스플레이", "Display"), i + 1,
                    displays[i].Bounds.Width, displays[i].Bounds.Height
                );
                bool selected = settings.DisplayMode == DisplayMode.Selected
                    && Array.IndexOf(settings.SelectedDisplays, name) >= 0;
                Add(items, title, selected, () => settings.ToggleDisplay(name));
            }
        }

        public static string PositionTitle(ClockSettings settings, MessagePosition position)
        {
            switch (position)
            {
                case MessagePosition.Top: return settings.Text("위", "Above");
                case MessagePosition.Bottom: return settings.Text("아래", "Below");
                case MessagePosition.Left: return settings.Text("왼쪽", "Left");
                default: return settings.Text("오른쪽", "Right");
            }
        }

        static void Add(ToolStripItemCollection items, string title, bool isChecked, Action action)
        {
            var item = new ToolStripMenuItem(title) { Checked = isChecked };
            item.Click += (sender, e) => action();
            items.Add(item);
        }

        static void AddHeader(ToolStripItemCollection items, string title)
        {
            items.Add(new ToolStripMenuItem(title) { Enabled = false });
        }

        ToolStripItemCollection AddSubmenu(string title)
        {
            var item = new ToolStripMenuItem(title);
            menu.Items.Add(item);
            return item.DropDownItems;
        }

        // MARK: windows

        void ShowSettings()
        {
            if (settingsForm == null || settingsForm.IsDisposed)
            {
                settingsForm = new SettingsForm(settings);
            }
            settingsForm.Show();
            settingsForm.Activate();
        }

        void ShowAbout()
        {
            if (aboutForm == null || aboutForm.IsDisposed) aboutForm = new AboutForm(settings);
            aboutForm.Show();
            aboutForm.Activate();
        }
    }
}
