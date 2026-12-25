/*
 * Project. Today-HangulClock-11 for Windows
 * User: MR.LEE(leeshoon1344@gmail.com)
 * License GPLv3
 */

using System;
using System.Diagnostics;
using System.Drawing;
using System.Windows.Forms;

namespace HangulClock
{
    /// <summary>A small dialog whose texts follow the chosen language.</summary>
    abstract class OptionsForm : Form
    {
        protected readonly ClockSettings Settings;

        protected OptionsForm(ClockSettings settings)
        {
            Settings = settings;
            Font = SystemFonts.MessageBoxFont;
            AutoScaleDimensions = new SizeF(96, 96);
            AutoScaleMode = AutoScaleMode.Dpi;
            AutoSize = true;
            AutoSizeMode = AutoSizeMode.GrowAndShrink;
            FormBorderStyle = FormBorderStyle.FixedDialog;
            MaximizeBox = false;
            MinimizeBox = false;
            StartPosition = FormStartPosition.CenterScreen;
            Icon = Program.Icon(SystemInformation.IconSize);
        }

        protected abstract void UpdateTexts();

        protected override void OnLoad(EventArgs e)
        {
            UpdateTexts();
            Settings.Changed += SettingsChanged;
            base.OnLoad(e);
        }

        protected override void OnFormClosed(FormClosedEventArgs e)
        {
            Settings.Changed -= SettingsChanged;
            base.OnFormClosed(e);
        }

        protected virtual void SettingsChanged(object sender, EventArgs e)
        {
            UpdateTexts();
        }

        protected static Label Explanation()
        {
            return new Label
            {
                AutoSize = true,
                ForeColor = SystemColors.GrayText,
                MaximumSize = new Size(330, 0),
                Margin = new Padding(3, 3, 3, 14)
            };
        }
    }

    /// <summary>Titles on the left, the options with their explanations on the right.</summary>
    sealed class SettingsForm : OptionsForm
    {
        readonly Label startupTitle = Title();
        readonly CheckBox startup = new CheckBox { AutoSize = true };
        readonly Label startupExplanation = Explanation();
        readonly Label messageTitle = Title();
        readonly CheckBox showsMessage = new CheckBox { AutoSize = true };
        readonly ComboBox position = new ComboBox
        {
            DropDownStyle = ComboBoxStyle.DropDownList, Width = 120
        };
        readonly TextBox message = new TextBox { Width = 330 };
        readonly Label messageExplanation = Explanation();
        readonly Button close = new Button { AutoSize = true, Anchor = AnchorStyles.Right };
        bool isUpdating;

        public SettingsForm(ClockSettings settings) : base(settings)
        {
            var table = new TableLayoutPanel
            {
                AutoSize = true,
                AutoSizeMode = AutoSizeMode.GrowAndShrink,
                ColumnCount = 2,
                Padding = new Padding(16)
            };
            table.Controls.Add(startupTitle, 0, 0);
            table.Controls.Add(startup, 1, 0);
            table.Controls.Add(startupExplanation, 1, 1);
            table.Controls.Add(messageTitle, 0, 2);
            table.Controls.Add(showsMessage, 1, 2);
            table.Controls.Add(position, 1, 3);
            table.Controls.Add(message, 1, 4);
            table.Controls.Add(messageExplanation, 1, 5);
            table.Controls.Add(close, 1, 6);
            Controls.Add(table);

            AcceptButton = close;
            CancelButton = close;
            close.Click += (sender, e) => Close();
            startup.Checked = LoginItem.IsEnabled;
            startup.CheckedChanged += (sender, e) => LoginItem.IsEnabled = startup.Checked;
            message.Text = settings.CustomMessage;

            // changes apply right away
            showsMessage.CheckedChanged += (sender, e) =>
            {
                if (!isUpdating) Settings.ShowsMessage = showsMessage.Checked;
            };
            position.SelectedIndexChanged += (sender, e) =>
            {
                if (!isUpdating) Settings.MessagePosition = (MessagePosition)position.SelectedIndex;
            };
            message.TextChanged += (sender, e) => Settings.CustomMessage = message.Text;
        }

        static Label Title()
        {
            return new Label
            {
                AutoSize = true,
                Anchor = AnchorStyles.Top | AnchorStyles.Right,
                Margin = new Padding(3, 5, 9, 3)
            };
        }

        protected override void UpdateTexts()
        {
            isUpdating = true;
            Text = Settings.Text("환경설정", "Settings");
            startupTitle.Text = Settings.Text("Windows 시작 시", "Startup");
            startup.Text = Settings.Text("자동으로 시작할게요!", "Open at login");
            startupExplanation.Text = Settings.Text(
                "로그인하면 시계가 자동으로 나타납니다. 파일을 옮기면 다시 켜야 합니다.",
                "The clock appears when you log in. Turn this on again if you move the file."
            );
            messageTitle.Text = Settings.Text("문구", "Message");
            showsMessage.Text = Settings.Text("시계 옆에 문구 보이기", "Show a message with the clock");
            messageExplanation.Text = Settings.Text(
                "비워 두면 이름과 기본 문구를 보여 줍니다. 줄을 바꾸려면 \\n 을 입력하세요.",
                "Leave this empty to show your name and the default message. "
                    + "Type \\n to start a new line."
            );
            close.Text = Settings.Text("확인", "OK");

            position.Items.Clear();
            foreach (MessagePosition choice in Enum.GetValues(typeof(MessagePosition)))
            {
                position.Items.Add(TrayApp.PositionTitle(Settings, choice));
            }
            position.SelectedIndex = (int)Settings.MessagePosition;
            showsMessage.Checked = Settings.ShowsMessage;
            position.Enabled = message.Enabled = Settings.ShowsMessage;
            isUpdating = false;
        }

        protected override void SettingsChanged(object sender, EventArgs e)
        {
            // refilling the list while the user types or picks from it is not needed
            if (message.Focused || position.DroppedDown) return;
            UpdateTexts();
        }
    }

    /// <summary>Details about this build and its authors, and the language choice.</summary>
    sealed class AboutForm : OptionsForm
    {
        const string DownloadPage =
            "https://github.com/dayyhong-chekevara/Today-HangulClock-11/releases/latest";

        readonly Label build = Line();
        readonly Label modifiedBy = Line();
        readonly LinkLabel download = new LinkLabel
        {
            AutoSize = true, Anchor = AnchorStyles.None, Margin = new Padding(3, 0, 3, 12)
        };
        readonly Label author = Line();
        readonly RadioButton korean = new RadioButton { AutoSize = true, Text = "한글" };
        readonly RadioButton english = new RadioButton { AutoSize = true, Text = "English" };

        public AboutForm(ClockSettings settings) : base(settings)
        {
            var picture = new PictureBox
            {
                Image = Program.Icon(new Size(256, 256)).ToBitmap(),
                SizeMode = PictureBoxSizeMode.Zoom,
                Size = new Size(80, 80),
                Anchor = AnchorStyles.None
            };
            Label name = Line();
            name.Text = "Today Hangul Clock";
            name.Font = new Font(Font.FontFamily, Font.Size + 3, FontStyle.Bold);
            name.Margin = new Padding(3, 8, 3, 12);
            build.Margin = author.Margin = new Padding(3, 0, 3, 12);

            Label copyright = Explanation();
            copyright.Anchor = AnchorStyles.None;
            copyright.TextAlign = ContentAlignment.MiddleCenter;
            copyright.MaximumSize = new Size(300, 0);
            copyright.Text = "Copyright \u00A9 2017 Lee Dora(leeshoon1344). "
                + "Released under the GNU General Public License v3.";

            var languages = new FlowLayoutPanel
            {
                AutoSize = true, Anchor = AnchorStyles.None, WrapContents = false
            };
            languages.Controls.Add(korean);
            languages.Controls.Add(english);

            var table = new TableLayoutPanel
            {
                AutoSize = true,
                AutoSizeMode = AutoSizeMode.GrowAndShrink,
                ColumnCount = 1,
                Padding = new Padding(24, 16, 24, 12)
            };
            table.Controls.AddRange(new Control[]
            {
                picture, name, build, modifiedBy, download, author, copyright, languages
            });
            Controls.Add(table);

            korean.Checked = settings.Language == AppLanguage.Korean;
            english.Checked = !korean.Checked;
            korean.CheckedChanged += (sender, e) =>
            {
                Settings.Language = korean.Checked ? AppLanguage.Korean : AppLanguage.English;
            };
            download.LinkClicked += (sender, e) => Process.Start(DownloadPage);
        }

        static Label Line()
        {
            return new Label
            {
                AutoSize = true,
                Anchor = AnchorStyles.None,
                TextAlign = ContentAlignment.MiddleCenter
            };
        }

        protected override void UpdateTexts()
        {
            Text = Settings.Text("한글시계 정보", "About");
            build.Text = Settings.Text("버전", "Version") + " " + BuildInfo.Version + "\n"
                + Settings.Text("최종 빌드", "Built") + ": " + BuildInfo.Date;
            modifiedBy.Text = Settings.Text("수정 작성자", "Modified by") + ": chekevara";
            download.Text = Settings.Text("GitHub 다운로드", "Download on GitHub");
            author.Text = Settings.Text("원작자", "Original author") + ": MR.LEE (LEE SANG HUN)";
        }
    }
}
