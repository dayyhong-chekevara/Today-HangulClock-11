/*
 * Project. Today-HangulClock-11 for Windows
 * User: MR.LEE(leeshoon1344@gmail.com)
 * License GPLv3
 */

using System;
using System.Collections.Generic;
using System.Drawing;
using System.Globalization;
using System.Linq;
using Microsoft.Win32;

namespace HangulClock
{
    enum ClockTheme { Black, White }
    enum MessagePosition { Top, Bottom, Left, Right }
    enum DisplayMode { All, Main, Selected }
    enum AppLanguage { Korean, English }

    /// <summary>The user's options, saved in the registry whenever they change.</summary>
    sealed class ClockSettings
    {
        const string KeyPath = @"Software\Today-HangulClock-11";
        const string DefaultMessage = "오늘도 수고한 당신에게";

        public static readonly int[] Sizes = { 50, 75, 100 };

        readonly bool persistent;
        ClockTheme theme = ClockTheme.White;
        int size = 100;
        bool isHidden;
        MessagePosition messagePosition = MessagePosition.Top;
        bool showsMessage = true;
        string customMessage = "";
        DisplayMode displayMode = DisplayMode.All;
        string[] selectedDisplays = new string[0];
        AppLanguage language = SystemLanguage;

        public event EventHandler Changed;

        /// <param name="persistent">False for tests: nothing is read or saved</param>
        public ClockSettings(bool persistent)
        {
            this.persistent = persistent;
            if (persistent) Load();
        }

        /// <summary>Korean on a Korean Windows, English everywhere else</summary>
        public static AppLanguage SystemLanguage
        {
            get
            {
                return CultureInfo.InstalledUICulture.TwoLetterISOLanguageName == "ko"
                    || CultureInfo.CurrentUICulture.TwoLetterISOLanguageName == "ko"
                    ? AppLanguage.Korean
                    : AppLanguage.English;
            }
        }

        public ClockTheme Theme
        {
            get { return theme; }
            set { theme = value; Save("Theme", value); }
        }

        /// <summary>In percent</summary>
        public int Size
        {
            get { return size; }
            set { size = value; Save("Size", value); }
        }

        public bool IsHidden
        {
            get { return isHidden; }
            set { isHidden = value; Save("Hidden", value); }
        }

        public MessagePosition MessagePosition
        {
            get { return messagePosition; }
            set { messagePosition = value; Save("MessagePosition", value); }
        }

        public bool ShowsMessage
        {
            get { return showsMessage; }
            set { showsMessage = value; Save("ShowsMessage", value); }
        }

        /// <summary>Empty for the default message</summary>
        public string CustomMessage
        {
            get { return customMessage; }
            set { customMessage = value; Save("CustomMessage", value); }
        }

        public DisplayMode DisplayMode
        {
            get { return displayMode; }
            set { displayMode = value; Save("DisplayMode", value); }
        }

        /// <summary>Device names of the displays for DisplayMode.Selected</summary>
        public string[] SelectedDisplays
        {
            get { return selectedDisplays; }
        }

        public AppLanguage Language
        {
            get { return language; }
            set
            {
                language = value;
                // keep following the system unless the user wants the other one
                Save("Language", value == SystemLanguage ? "" : value.ToString());
            }
        }

        public Color Color
        {
            get { return theme == ClockTheme.Black ? Color.Black : Color.White; }
        }

        public bool IsMessageBeside
        {
            get
            {
                return messagePosition == MessagePosition.Left
                    || messagePosition == MessagePosition.Right;
            }
        }

        /// <summary>The text to show, or null when there is none</summary>
        public string Message
        {
            get
            {
                if (!showsMessage) return null;

                string custom = customMessage.Trim();
                if (custom.Length > 0) return custom.Replace("\\n", "\n");

                // next to the clock there is only room for short lines
                string separator = IsMessageBeside ? "\n" : " ";
                return string.Join(separator, new[] { UserInfo.FullName, DefaultMessage }
                    .Where(part => part.Length > 0));
            }
        }

        /// <summary>Picks the text for the current language</summary>
        public string Text(string korean, string english)
        {
            return language == AppLanguage.Korean ? korean : english;
        }

        public void ToggleDisplay(string name)
        {
            var names = new List<string>(
                displayMode == DisplayMode.Selected ? selectedDisplays : new string[0]
            );
            if (!names.Remove(name)) names.Add(name);

            selectedDisplays = names.ToArray();
            displayMode = names.Count == 0 ? DisplayMode.All : DisplayMode.Selected;
            Write("SelectedDisplays", string.Join("|", selectedDisplays));
            Save("DisplayMode", displayMode);
        }

        void Load()
        {
            using (RegistryKey key = Registry.CurrentUser.OpenSubKey(KeyPath))
            {
                if (key == null) return;

                theme = Read(key, "Theme", theme);
                size = Sizes.Contains(Read(key, "Size", size)) ? Read(key, "Size", size) : size;
                isHidden = Read(key, "Hidden", isHidden);
                messagePosition = Read(key, "MessagePosition", messagePosition);
                showsMessage = Read(key, "ShowsMessage", showsMessage);
                customMessage = Read(key, "CustomMessage", customMessage);
                displayMode = Read(key, "DisplayMode", displayMode);
                selectedDisplays = Read(key, "SelectedDisplays", "")
                    .Split(new[] { '|' }, StringSplitOptions.RemoveEmptyEntries);
                language = Read(key, "Language", language);
            }
        }

        static T Read<T>(RegistryKey key, string name, T fallback)
        {
            string text = key.GetValue(name) as string;
            if (text == null) return fallback;
            try
            {
                if (!typeof(T).IsEnum)
                {
                    return (T)Convert.ChangeType(text, typeof(T), CultureInfo.InvariantCulture);
                }
                return Enum.IsDefined(typeof(T), text) ? (T)Enum.Parse(typeof(T), text) : fallback;
            }
            catch (FormatException)
            {
                return fallback;
            }
            catch (OverflowException)
            {
                return fallback;
            }
        }

        void Save(string name, object value)
        {
            Write(name, value);
            EventHandler handler = Changed;
            if (handler != null) handler(this, EventArgs.Empty);
        }

        void Write(string name, object value)
        {
            if (!persistent) return;
            using (RegistryKey key = Registry.CurrentUser.CreateSubKey(KeyPath))
            {
                key.SetValue(name, Convert.ToString(value, CultureInfo.InvariantCulture));
            }
        }
    }

    /// <summary>Starts the app when the user logs in.</summary>
    static class LoginItem
    {
        const string KeyPath = @"Software\Microsoft\Windows\CurrentVersion\Run";
        const string Name = "Today-HangulClock-11";

        static string Command
        {
            get { return "\"" + System.Windows.Forms.Application.ExecutablePath + "\""; }
        }

        public static bool IsEnabled
        {
            get
            {
                using (RegistryKey key = Registry.CurrentUser.OpenSubKey(KeyPath))
                {
                    return key != null && string.Equals(
                        key.GetValue(Name) as string, Command, StringComparison.OrdinalIgnoreCase
                    );
                }
            }
            set
            {
                using (RegistryKey key = Registry.CurrentUser.CreateSubKey(KeyPath))
                {
                    if (value) key.SetValue(Name, Command);
                    else key.DeleteValue(Name, false);
                }
            }
        }
    }
}
