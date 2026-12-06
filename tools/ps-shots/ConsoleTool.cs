// Drives a real console window for the PowerShell edition screenshots (CI only).
//   ConsoleTool send <pid> <text>         types text into that process's console ("\n" = Enter)
//   ConsoleTool wait <pid> <regex> <sec>  waits until the visible window text matches
//   ConsoleTool text <pid>                prints the visible window text
//   ConsoleTool shot <hwnd> <file.png>    saves the window as it is drawn on screen
//   ConsoleTool hwnd <pid>                prints the window of that process's console
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;

static class ConsoleTool
{
    [StructLayout(LayoutKind.Explicit, CharSet = CharSet.Unicode)]
    struct KEY_EVENT_RECORD
    {
        [FieldOffset(0)] public int bKeyDown;
        [FieldOffset(4)] public short wRepeatCount;
        [FieldOffset(6)] public short wVirtualKeyCode;
        [FieldOffset(8)] public short wVirtualScanCode;
        [FieldOffset(10)] public char UnicodeChar;
        [FieldOffset(12)] public int dwControlKeyState;
    }
    [StructLayout(LayoutKind.Explicit)]
    struct INPUT_RECORD
    {
        [FieldOffset(0)] public short EventType;
        [FieldOffset(4)] public KEY_EVENT_RECORD KeyEvent;
    }
    [StructLayout(LayoutKind.Sequential)] struct COORD { public short X, Y; }
    [StructLayout(LayoutKind.Sequential)] struct SMALL_RECT { public short Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)]
    struct CSBI { public COORD Size, Cursor; public short Attr; public SMALL_RECT Window; public COORD Max; }
    [StructLayout(LayoutKind.Sequential)] struct RECT { public int L, T, R, B; }

    [DllImport("kernel32.dll")] static extern bool FreeConsole();
    [DllImport("kernel32.dll")] static extern IntPtr GetConsoleWindow();
    [DllImport("kernel32.dll")] static extern bool AttachConsole(int pid);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
    static extern IntPtr CreateFile(string name, uint access, uint share, IntPtr sec, uint disp, uint flags, IntPtr tmpl);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
    static extern bool WriteConsoleInput(IntPtr h, INPUT_RECORD[] buf, int len, out int written);
    [DllImport("kernel32.dll")] static extern bool GetConsoleScreenBufferInfo(IntPtr h, out CSBI info);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
    static extern bool ReadConsoleOutputCharacter(IntPtr h, StringBuilder sb, int len, COORD at, out int read);
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out RECT r);
    [DllImport("user32.dll")] static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint flags);
    [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern short VkKeyScan(char c);

    const uint GENERIC_RW = 0xC0000000, SHARE_RW = 3, OPEN_EXISTING = 3;

    static int Main(string[] a)
    {
        // Bind the output streams now: after attaching to another console they would write into that window.
        var o = Console.Out; var e = Console.Error;
        try
        {
            switch (a[0])
            {
                case "send": return Send(int.Parse(a[1]), a[2].Replace("\\n", "\n"));
                case "wait": return Wait(int.Parse(a[1]), a[2], int.Parse(a[3]));
                case "text": Console.Out.Write(Text(int.Parse(a[1]))); return 0;
                case "shot": return Shot(new IntPtr(long.Parse(a[1])), a[2]);
                case "hwnd": Open(int.Parse(a[1]), "CONOUT$"); o.WriteLine(GetConsoleWindow().ToInt64()); return 0;
            }
        }
        catch (Exception ex) { Console.Error.WriteLine(ex.Message); }
        return 2;
    }

    static IntPtr Open(int pid, string name)
    {
        FreeConsole();
        if (!AttachConsole(pid)) throw new Exception("AttachConsole failed for " + pid);
        return CreateFile(name, GENERIC_RW, SHARE_RW, IntPtr.Zero, OPEN_EXISTING, 0, IntPtr.Zero);
    }

    static int Send(int pid, string text)
    {
        var h = Open(pid, "CONIN$");
        foreach (var ch in text)
        {
            var c = ch == '\n' ? '\r' : ch;
            short scan = c == '\r' ? (short)0x0D : VkKeyScan(c);
            short vk = (short)(scan == -1 ? 0 : scan & 0xFF);
            int shift = scan != -1 && (scan & 0x100) != 0 ? 0x10 : 0;
            var recs = new INPUT_RECORD[2];
            for (int i = 0; i < 2; i++)
            {
                recs[i].EventType = 1;
                recs[i].KeyEvent.bKeyDown = i == 0 ? 1 : 0;
                recs[i].KeyEvent.wRepeatCount = 1;
                recs[i].KeyEvent.wVirtualKeyCode = vk;
                recs[i].KeyEvent.UnicodeChar = c;
                recs[i].KeyEvent.dwControlKeyState = shift;
            }
            int w;
            WriteConsoleInput(h, recs, 2, out w);
            Thread.Sleep(25);
        }
        CloseHandle(h);
        return 0;
    }

    static string Text(int pid)
    {
        var h = Open(pid, "CONOUT$");
        CSBI info;
        GetConsoleScreenBufferInfo(h, out info);
        var sb = new StringBuilder();
        for (short y = info.Window.Top; y <= info.Window.Bottom; y++)
        {
            int width = info.Window.Right - info.Window.Left + 1, read;
            var line = new StringBuilder(width);
            ReadConsoleOutputCharacter(h, line, width, new COORD { X = info.Window.Left, Y = y }, out read);
            sb.AppendLine(line.ToString(0, Math.Min(read, line.Length)).TrimEnd());
        }
        CloseHandle(h);
        return sb.ToString();
    }

    static int Wait(int pid, string pattern, int seconds)
    {
        var re = new Regex(pattern);
        var end = DateTime.UtcNow.AddSeconds(seconds);
        string last = "";
        while (DateTime.UtcNow < end)
        {
            try { last = Text(pid); if (re.IsMatch(last)) return 0; } catch (Exception) { }
            Thread.Sleep(300);
        }
        Console.Out.Write(last);
        return 1;
    }

    static int Shot(IntPtr hwnd, string file)
    {
        SetForegroundWindow(hwnd);
        Thread.Sleep(300);
        RECT r;
        GetWindowRect(hwnd, out r);
        int w = r.R - r.L, h = r.B - r.T;
        using (var bmp = new Bitmap(w, h, PixelFormat.Format32bppArgb))
        {
            using (var g = Graphics.FromImage(bmp))
            {
                var hdc = g.GetHdc();
                bool ok = PrintWindow(hwnd, hdc, 2);
                g.ReleaseHdc(hdc);
                if (!ok || Blank(bmp)) g.CopyFromScreen(r.L, r.T, 0, 0, new Size(w, h));
            }
            bmp.Save(file, ImageFormat.Png);
            return Blank(bmp) ? 1 : 0;
        }
    }

    // A capture that failed comes out as one flat color.
    static bool Blank(Bitmap b)
    {
        var first = b.GetPixel(b.Width / 2, b.Height / 2).ToArgb();
        for (int y = 0; y < b.Height; y += 7)
            for (int x = 0; x < b.Width; x += 7)
                if (b.GetPixel(x, y).ToArgb() != first) return false;
        return true;
    }
}
