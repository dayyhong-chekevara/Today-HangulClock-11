/*
 * Project. Today-HangulClock-11 for Windows
 * User: MR.LEE(leeshoon1344@gmail.com)
 * License GPLv3
 */

using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Linq;

namespace HangulClock
{
    /// <summary>
    /// Draws the clock and its message into a transparent picture that just fits.
    /// The measures are those of the Mac version (ClockView.swift), relative to the
    /// center: there is as much room on opposite sides.
    /// </summary>
    static class ClockRenderer
    {
        const float FaceSize = 430;
        const float FacePadding = 50;
        const float FontSize = 50;
        const float RowHeight = 55;
        const float LetterWidth = 43.3f;
        const float ColumnWidth = 56.4f;
        const float CornerLength = 70;
        const float CornerWidth = 10;
        const float SpaceBelowTopMessage = 105;
        const float SpaceAboveBottomMessage = 80;
        const float SideMessageWidth = 400;
        const float SideMessageOffset = 245;
        const float Margin = 10;

        public static readonly FontFamily Family = FindFamily();

        /// <param name="scale">Pixels per unit: display scaling times clock size</param>
        /// <param name="available">The part of the screen that the clock may use</param>
        public static Bitmap Render(
            ClockSettings settings, DateTime time, float scale, Size available)
        {
            RectangleF face = FaceRect(settings);
            string message = settings.Message;

            using (GraphicsPath text = message == null
                ? new GraphicsPath()
                : MessagePath(settings, message, face, available.Width / scale))
            {
                RectangleF content = face;
                if (text.PointCount > 0) content = RectangleF.Union(content, text.GetBounds());

                float halfWidth = Math.Max(-content.Left, content.Right) + Margin;
                float halfHeight = Math.Max(-content.Top, content.Bottom) + Margin;
                int width = Math.Min((int)Math.Ceiling(halfWidth * scale) * 2, available.Width);
                int height = Math.Min((int)Math.Ceiling(halfHeight * scale) * 2, available.Height);

                var image = new Bitmap(
                    Math.Max(width, 1), Math.Max(height, 1), PixelFormat.Format32bppPArgb
                );
                using (Graphics graphics = Graphics.FromImage(image))
                using (var brush = new SolidBrush(settings.Color))
                {
                    graphics.SmoothingMode = SmoothingMode.AntiAlias;
                    graphics.PixelOffsetMode = PixelOffsetMode.HighQuality;
                    graphics.TranslateTransform(width / 2f, height / 2f);
                    graphics.ScaleTransform(scale, scale);

                    DrawCorners(graphics, brush, face);
                    DrawLetters(graphics, settings.Color, face, time);
                    graphics.FillPath(brush, text);
                }
                return image;
            }
        }

        static RectangleF FaceRect(ClockSettings settings)
        {
            float x = 0, y = 0;
            if (settings.Message != null)
            {
                switch (settings.MessagePosition)
                {
                    case MessagePosition.Top: y = 77.5f; break;
                    case MessagePosition.Bottom: y = -92.5f; break;
                    case MessagePosition.Left: x = 230; break;
                    case MessagePosition.Right: x = -230; break;
                }
            }
            return new RectangleF(x - FaceSize / 2, y - FaceSize / 2, FaceSize, FaceSize);
        }

        static GraphicsPath MessagePath(
            ClockSettings settings, string message, RectangleF face, float availableWidth)
        {
            float maxWidth = settings.IsMessageBeside
                ? SideMessageWidth
                : Math.Max(FaceSize, availableWidth - 80);

            // lay out the text around (0, 0), then move it to its place
            var path = new GraphicsPath(FillMode.Winding);
            using (var format = new StringFormat(StringFormat.GenericTypographic))
            {
                format.Alignment = StringAlignment.Center;
                path.AddString(
                    Wrap(message, maxWidth), Family, (int)FontStyle.Regular, FontSize,
                    PointF.Empty, format
                );
            }
            if (path.PointCount == 0) return path;

            RectangleF bounds = path.GetBounds();
            float x = 0, y = 0;
            switch (settings.MessagePosition)
            {
                case MessagePosition.Top:
                    y = face.Top - SpaceBelowTopMessage - bounds.Bottom;
                    break;
                case MessagePosition.Bottom:
                    y = face.Bottom + SpaceAboveBottomMessage - bounds.Top;
                    break;
                case MessagePosition.Left:
                    x = -SideMessageOffset;
                    y = -(bounds.Top + bounds.Height / 2);
                    break;
                case MessagePosition.Right:
                    x = SideMessageOffset;
                    y = -(bounds.Top + bounds.Height / 2);
                    break;
            }
            using (var matrix = new Matrix(1, 0, 0, 1, x, y)) path.Transform(matrix);
            return path;
        }

        /// <summary>
        /// Breaks lines that are too wide between words. GDI+ would also break Korean
        /// text in the middle of a word.
        /// </summary>
        static string Wrap(string text, float maxWidth)
        {
            var lines = new List<string>();
            using (var image = new Bitmap(1, 1))
            using (Graphics graphics = Graphics.FromImage(image))
            using (var font = new Font(Family, FontSize, GraphicsUnit.Pixel))
            {
                foreach (string paragraph in text.Split('\n'))
                {
                    string line = "";
                    foreach (string word in paragraph.Split(' '))
                    {
                        string longer = line.Length == 0 ? word : line + " " + word;
                        float width = graphics.MeasureString(
                            longer, font, PointF.Empty, StringFormat.GenericTypographic
                        ).Width;
                        if (width > maxWidth && line.Length > 0)
                        {
                            lines.Add(line);
                            longer = word;
                        }
                        line = longer;
                    }
                    lines.Add(line);
                }
            }
            return string.Join("\n", lines);
        }

        static void DrawCorners(Graphics graphics, Brush brush, RectangleF face)
        {
            const float rest = CornerLength - CornerWidth;
            graphics.FillRectangle(brush, face.Left, face.Top, CornerLength, CornerWidth);
            graphics.FillRectangle(brush, face.Left, face.Top + CornerWidth, CornerWidth, rest);
            graphics.FillRectangle(
                brush, face.Right - CornerLength, face.Bottom - CornerWidth,
                CornerLength, CornerWidth
            );
            graphics.FillRectangle(
                brush, face.Right - CornerWidth, face.Bottom - CornerLength, CornerWidth, rest
            );
        }

        static void DrawLetters(Graphics graphics, Color color, RectangleF face, DateTime time)
        {
            HashSet<int> lit = ClockFace.LitCells(time.Hour, time.Minute);
            using (var dim = new GraphicsPath(FillMode.Winding))
            using (var bright = new GraphicsPath(FillMode.Winding))
            using (var dimBrush = new SolidBrush(Color.FromArgb(51, color)))
            using (var brightBrush = new SolidBrush(color))
            using (var shadowBrush = new SolidBrush(Color.FromArgb(102, 105, 105, 105)))
            using (var format = new StringFormat(StringFormat.GenericTypographic))
            {
                format.Alignment = StringAlignment.Center;
                float lineHeight = FontSize * Family.GetLineSpacing(FontStyle.Regular)
                    / Family.GetEmHeight(FontStyle.Regular);

                for (int row = 0; row < ClockFace.Letters.Length; row++)
                {
                    for (int column = 0; column < ClockFace.Letters[row].Length; column++)
                    {
                        var position = new PointF(
                            face.Left + FacePadding + LetterWidth / 2 + column * ColumnWidth,
                            face.Top + FacePadding + row * RowHeight + (RowHeight - lineHeight) / 2
                        );
                        (lit.Contains(row * 10 + column) ? bright : dim).AddString(
                            ClockFace.Letters[row][column].ToString(),
                            Family, (int)FontStyle.Regular, FontSize, position, format
                        );
                    }
                }

                graphics.FillPath(dimBrush, dim);
                GraphicsState state = graphics.Save();
                graphics.TranslateTransform(1, 1);
                graphics.FillPath(shadowBrush, bright);
                graphics.Restore(state);
                graphics.FillPath(brightBrush, bright);
            }
        }

        /// <summary>The lightest Korean font that comes with Windows</summary>
        static FontFamily FindFamily()
        {
            string[] names = { "Malgun Gothic Semilight", "맑은 고딕 Semilight", "Malgun Gothic", "맑은 고딕" };
            foreach (string name in names)
            {
                try
                {
                    var family = new FontFamily(name);
                    if (family.IsStyleAvailable(FontStyle.Regular)) return family;
                    family.Dispose();
                }
                catch (ArgumentException)
                {
                    // not installed
                }
            }
            return FontFamily.GenericSansSerif;
        }
    }
}
