/*
 * Project. Today-HangulClock-11 for Windows
 * User: MR.LEE(leeshoon1344@gmail.com)
 * License GPLv3
 */

using System;
using System.Drawing;
using System.IO;
using System.Reflection;
using System.Threading;
using System.Windows.Forms;

[assembly: AssemblyTitle("Today Hangul Clock")]
[assembly: AssemblyProduct("Today Hangul Clock")]
[assembly: AssemblyCopyright("Copyright \u00A9 2017 Lee Dora(leeshoon1344). GPLv3")]

namespace HangulClock
{
    static class Program
    {
        [STAThread]
        static void Main()
        {
            bool isFirst;
            using (new Mutex(true, "Today-HangulClock-11", out isFirst))
            {
                // a second copy would draw a second clock
                if (!isFirst) return;

                Application.EnableVisualStyles();
                Application.SetCompatibleTextRenderingDefault(false);
                Application.Run(new TrayApp());
            }
        }

        /// <summary>The app's icon in the best available size</summary>
        public static Icon Icon(Size size)
        {
            using (Stream stream = Assembly.GetExecutingAssembly()
                .GetManifestResourceStream("app.ico"))
            {
                return new Icon(stream, size);
            }
        }
    }
}
