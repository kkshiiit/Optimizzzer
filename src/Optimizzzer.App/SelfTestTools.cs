using System;
using System.IO;
using System.Linq;
using System.Windows;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using Optimizzzer.App.Shell;
using Optimizzzer.Core;
using Optimizzzer.Core.Tools;
using Optimizzzer.Windows;

namespace Optimizzzer.App
{
    /// <summary>
    /// Self-test steps that change the machine. They only run when CI sets OPTIMIZZZER_SELFTEST_APPLY=1
    /// on a throwaway runner, and each one puts back what it changed.
    /// </summary>
    internal static class SelfTestTools
    {
        public static readonly string ShotsDir = Path.Combine(Path.GetTempPath(), "optimizzzer-shots");

        public static void Screenshot(Window w, string name)
        {
            Directory.CreateDirectory(ShotsDir);
            // Render the client area only: the window's outer size includes the frame, which WPF leaves blank.
            var root = w.Content as FrameworkElement ?? (FrameworkElement)w;
            int width = (int)Math.Ceiling(root.ActualWidth), height = (int)Math.Ceiling(root.ActualHeight);
            if (width <= 0 || height <= 0) return;
            var bmp = new RenderTargetBitmap(width, height, 96, 96, PixelFormats.Pbgra32);
            var brush = new VisualBrush(root);
            var dv = new DrawingVisual();
            using (var dc = dv.RenderOpen())
            {
                dc.DrawRectangle(w.Background ?? Brushes.White, null, new Rect(0, 0, width, height));
                dc.DrawRectangle(brush, null, new Rect(0, 0, width, height));
            }
            bmp.Render(dv);
            var enc = new PngBitmapEncoder();
            enc.Frames.Add(BitmapFrame.Create(bmp));
            var safe = string.Concat(name.Select(c => char.IsLetterOrDigit(c) || c == '-' ? c : '_'));
            using (var fs = File.Create(Path.Combine(ShotsDir, safe + ".png"))) enc.Save(fs);
        }

        /// <summary>Findings of the Shitakoi UX laws check (docs/LEYES-UX.md), gathered while the screens are photographed.</summary>
        public static readonly System.Collections.Generic.List<string> UxFindings = new System.Collections.Generic.List<string>();

        /// <summary>
        /// Shitakoi UX laws (docs/LEYES-UX.md): on a computer everything you click is at least 32 px,
        /// nothing goes past the window's sides, and buttons that are only an icon have a name for Narrator.
        /// </summary>
        public static void UxCheck(Window w, string where)
        {
            var root = w.Content as FrameworkElement;
            if (root == null) return;
            const double min = 32;
            var view = new Rect(0, 0, root.ActualWidth, root.ActualHeight);
            void Walk(DependencyObject d)
            {
                int n = VisualTreeHelper.GetChildrenCount(d);
                for (int i = 0; i < n; i++)
                {
                    var c = VisualTreeHelper.GetChild(d, i);
                    var fe = c as FrameworkElement;
                    if (fe != null && !fe.IsVisible) continue;
                    if (c is System.Windows.Controls.Primitives.ScrollBar) continue; // the scroll bar's own parts follow Windows, not this app
                    bool clickable = c is System.Windows.Controls.Primitives.ButtonBase || c is System.Windows.Controls.ComboBox
                        || c is System.Windows.Controls.TextBox || c is System.Windows.Controls.Slider;
                    if (fe != null && clickable)
                    {
                        Rect box;
                        try { box = fe.TransformToAncestor(root).TransformBounds(new Rect(fe.RenderSize)); }
                        catch (InvalidOperationException) { continue; }
                        // A control in the window's rows that sits past either side counts, even when it is
                        // wholly outside; one scrolled away above or below does not.
                        bool inRows = box.Bottom > 0 && box.Top < view.Height;
                        if (box.Width >= 1 && box.Height >= 1 && inRows && (box.Left < -0.5 || box.Right > view.Width + 0.5))
                        {
                            var sideText = TextOf(fe);
                            UxFindings.Add(where + ": " + c.GetType().Name + " '" + (sideText.Length > 0 ? sideText : "(no text)") + "' goes past the side of the window");
                        }
                        if (box.Width >= 1 && box.Height >= 1 && box.IntersectsWith(view))
                        {
                            var text = TextOf(fe);
                            var label = c.GetType().Name + " '" + (text.Length > 0 ? text : "(no text)") + "'";
                            if (box.Width + 0.5 < min || box.Height + 0.5 < min)
                                UxFindings.Add(where + ": [Fitts] " + label + " is " + Math.Round(box.Width) + " x " + Math.Round(box.Height) + ", less than " + min + " x " + min);
                            if (c is System.Windows.Controls.Primitives.ButtonBase && text.Length == 0
                                && string.IsNullOrWhiteSpace(System.Windows.Automation.AutomationProperties.GetName(fe))
                                && string.IsNullOrWhiteSpace(fe.ToolTip as string))
                                UxFindings.Add(where + ": icon button with no name for Narrator at " + Math.Round(box.Left) + "," + Math.Round(box.Top));
                        }
                        continue; // a control's own parts are not checked one by one
                    }
                    Walk(c);
                }
            }
            Walk(root);
        }

        static string TextOf(DependencyObject d)
        {
            var name = System.Windows.Automation.AutomationProperties.GetName(d);
            if (!string.IsNullOrWhiteSpace(name)) return name.Trim();
            if (d is System.Windows.Controls.ContentControl cc && cc.Content is string s && s.Trim().Length > 0) return s.Trim();
            if (d is System.Windows.Controls.TextBlock tb && !string.IsNullOrWhiteSpace(tb.Text)) return tb.Text.Trim();
            if (d is System.Windows.Controls.TextBox) return "text box";
            int n = VisualTreeHelper.GetChildrenCount(d);
            for (int i = 0; i < n; i++)
            {
                var t = TextOf(VisualTreeHelper.GetChild(d, i));
                if (t.Length > 0) return t.Length > 40 ? t.Substring(0, 40) : t;
            }
            return "";
        }

        /// <summary>Writes revision-ux.txt next to the screenshots and returns how many different findings there are.</summary>
        public static int UxReport()
        {
            Directory.CreateDirectory(ShotsDir);
            var groups = UxFindings.Select(f => { var k = f.IndexOf(": ", StringComparison.Ordinal); return (where: f.Substring(0, k), what: f.Substring(k + 2)); })
                .GroupBy(f => f.what).ToList();
            var sb = new System.Text.StringBuilder();
            sb.AppendLine("Shitakoi UX laws check (docs/LEYES-UX.md)");
            sb.AppendLine("Different findings: " + groups.Count);
            foreach (var g in groups)
                sb.AppendLine("- " + g.Key + " (" + g.Count() + " times, in " + string.Join(", ", g.Select(x => x.where).Distinct().Take(4)) + ")");
            File.WriteAllText(Path.Combine(ShotsDir, "revision-ux.txt"), sb.ToString());
            return groups.Count;
        }

        public static void Run(AppState state, Action<string, Action> check, Action<string> log)
        {
            var win = state.Win;

            check("restore point", () =>
            {
                const string key = @"SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore";
                var before = win.Registry.GetValue(Hive.LocalMachine, key, "SystemRestorePointCreationFrequency");
                var err = new WinRestorePoint(win.Registry, win.Process).Create("Optimizzzer self-test");
                var isServer = (state.Ctx.Info.ProductName ?? "").IndexOf("Server", StringComparison.OrdinalIgnoreCase) >= 0;
                log(state.Ctx.Info.ProductName + ": " + (err == null ? "restore point created" : "restore point not created: " + err));
                // Windows Server has no System Restore; on Windows 10/11 it must work.
                if (err != null && !isServer) throw new Exception("restore point failed on a client Windows: " + err);
                if (err == null)
                {
                    var points = 0;
                    using (var searcher = new System.Management.ManagementObjectSearcher(@"root\default", "SELECT Description FROM SystemRestore"))
                        foreach (System.Management.ManagementObject o in searcher.Get())
                            if (Convert.ToString(o["Description"]) == "Optimizzzer self-test") points++;
                    log("restore points named 'Optimizzzer self-test' found: " + points);
                    if (points == 0) throw new Exception("restore point reported as created but not listed");
                }
                var after = win.Registry.GetValue(Hive.LocalMachine, key, "SystemRestorePointCreationFrequency");
                if (!Equals(before, after)) throw new Exception("the 24 h frequency limit was not put back");
            });

            check("cleanup", () =>
            {
                var dir = Path.Combine(Path.GetTempPath(), "optz-selftest");
                Directory.CreateDirectory(dir);
                var oldFile = Path.Combine(dir, "old.tmp");
                var newFile = Path.Combine(dir, "new.tmp");
                File.WriteAllBytes(oldFile, new byte[4096]);
                File.WriteAllBytes(newFile, new byte[100]);
                File.SetLastWriteTime(oldFile, DateTime.Now.AddDays(-3));
                var engine = new CleanupEngine();
                foreach (var t in CleanupCatalog.All)
                {
                    var e = engine.Estimate(t, win.Cleanup);
                    log("estimate " + t.Id + ": " + (e.Measurable ? e.Bytes + " bytes in " + e.Files + " files" : "measured when run"));
                }
                foreach (var id in new[] { "userTemp", "thumbs", "crashDumps", "recycleBin", "wuCache" })
                {
                    var r = engine.Run(CleanupCatalog.All.First(t => t.Id == id), win.Cleanup);
                    log("clean " + id + ": freed " + r.FreedBytes + ", deleted " + r.Deleted + ", skipped " + r.Skipped + (r.Error != null ? ", error " + r.Error : ""));
                    if (r.Error != null) throw new Exception(id + ": " + r.Error);
                }
                if (File.Exists(oldFile)) throw new Exception("old temp file was not deleted");
                if (!File.Exists(newFile)) throw new Exception("recent temp file was deleted");
                using (var sc = new System.ServiceProcess.ServiceController("wuauserv"))
                    log("wuauserv after cleanup: " + sc.Status);
                Directory.Delete(dir, true);
            });

            check("dns change and restore", () =>
            {
                var adapters = win.Dns.Adapters();
                if (adapters.Count == 0) { log("no connected adapter, skipped"); return; }
                var a = adapters[0];
                var original = string.Join(",", a.Servers.OrderBy(x => x));
                log("adapter " + a.Name + " servers " + original + (a.Automatic ? " (automatic)" : " (static)"));
                var cloudflare = DnsCatalog.All.First(p => p.Id == "cloudflare");
                try
                {
                    win.Dns.Apply(cloudflare, new[] { a });
                    var now = win.Dns.Adapters().First(x => x.Id == a.Id);
                    log("after apply: " + string.Join(",", now.Servers));
                    if (!now.Servers.Contains("1.1.1.1")) throw new Exception("1.1.1.1 was not set");
                    if (DnsCatalog.Match(now.Servers)?.Id != "cloudflare") throw new Exception("the page would not show Cloudflare as in use");
                    var lat = DnsBenchmark.MeasureAsync(cloudflare).GetAwaiter().GetResult();
                    log("cloudflare median " + (lat.MedianMs?.ToString("0.0") ?? "no answer") + " ms, failures " + lat.Failures);
                }
                finally
                {
                    win.Dns.Restore();
                }
                var restored = string.Join(",", win.Dns.Adapters().First(x => x.Id == a.Id).Servers.OrderBy(x => x));
                log("after restore: " + restored);
                if (restored != original) throw new Exception("DNS not restored: " + restored + " vs " + original);
                if (win.Dns.HasBackup) throw new Exception("backup file left behind");
            });

            check("remove a Store app", () =>
            {
                var apps = win.Appx.List();
                log(apps.Count + " Appx packages, " + apps.Count(x => !x.IsSystem && !x.IsFramework && !x.NonRemovable) + " removable");
                var target = new[] { "Microsoft.WindowsFeedbackHub", "Microsoft.GetHelp", "Microsoft.Getstarted", "Microsoft.BingWeather", "Microsoft.MicrosoftSolitaireCollection" }
                    .FirstOrDefault(n => apps.Any(x => x.Name == n));
                if (target == null) { log("none of the test apps is installed here, removal skipped"); return; }
                win.Appx.Remove(target);
                if (win.Appx.List().Any(x => x.Name == target)) throw new Exception(target + " still installed");
                log("removed " + target);
            });

            check("repair (network reset and DISM health check)", () =>
            {
                var task = RepairCatalog.All.First(t => t.Id == "network");
                foreach (var step in task.Steps)
                {
                    int lines = 0;
                    var code = win.Process.RunStreaming(step.File, step.Args, _ => lines++, System.Threading.CancellationToken.None);
                    log(step + " exit " + code + ", " + lines + " lines");
                    if (code != 0 && !step.TolerateExitCode) throw new Exception(step + " failed");
                }
                string last = null;
                var dism = win.Process.RunStreaming("DISM.exe", "/Online /Cleanup-Image /CheckHealth", l => last = l, System.Threading.CancellationToken.None);
                log("DISM CheckHealth exit " + dism + ": " + last);
                if (dism != 0) throw new Exception("DISM failed");
                if (last != null && last.IndexOf('\0') >= 0) throw new Exception("UTF-16 output not cleaned");
            });

            check("startup programs toggle", () =>
            {
                const string run = @"Software\Microsoft\Windows\CurrentVersion\Run";
                const string name = "OptimizzzerSelfTest";
                win.Registry.SetValue(Hive.CurrentUser, run, name, RegValue.Str("\"" + Path.Combine(Environment.SystemDirectory, "notepad.exe") + "\""));
                try
                {
                    var item = win.Startup.List().First(i => i.Name == name);
                    if (!item.Enabled) throw new Exception("new entry should start enabled");
                    win.Startup.SetEnabled(item, false);
                    if (win.Startup.List().First(i => i.Name == name).Enabled) throw new Exception("disable did not stick");
                    win.Startup.SetEnabled(item, true);
                    if (!win.Startup.List().First(i => i.Name == name).Enabled) throw new Exception("enable did not stick");
                    log("startup list " + win.Startup.List().Count + " entries; toggle works");
                }
                finally
                {
                    win.Registry.DeleteValue(Hive.CurrentUser, run, name);
                    win.Registry.DeleteValue(Hive.CurrentUser, @"Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run", name);
                }
            });

            check("services and scheduled tasks lists", () =>
            {
                var services = ServiceList.Load(win.Services);
                var tasks = win.Tasks.List();
                log(services.Count + " services (" + services.Count(x => x.Protected) + " locked), " + tasks.Count + " scheduled tasks");
                if (services.Count < 50 || !services.Any(x => x.Name == "RpcSs" && x.Protected)) throw new Exception("service list looks wrong");
                if (tasks.Count < 20) throw new Exception("task list looks wrong");
            });

            check("uninstall a program and clean its leftovers", () =>
            {
                const string name = "OptzSelfTest App";
                var unKey = @"SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\OptzSelfTest";
                var folder = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), name);
                var data = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), name);
                Directory.CreateDirectory(folder);
                File.WriteAllText(Path.Combine(folder, "app.txt"), "self-test");
                Directory.CreateDirectory(data);
                File.WriteAllText(Path.Combine(data, "settings.txt"), "self-test");
                using (var k = Microsoft.Win32.RegistryKey.OpenBaseKey(Microsoft.Win32.RegistryHive.CurrentUser, Microsoft.Win32.RegistryView.Default).CreateSubKey(@"Software\" + name))
                    k.SetValue("x", 1);
                // A program whose uninstaller only removes its own Uninstall entry, like many real ones that leave files behind.
                var removeEntry = "cmd.exe /c reg delete \"HKLM\\" + unKey + "\" /f";
                using (var k = Microsoft.Win32.RegistryKey.OpenBaseKey(Microsoft.Win32.RegistryHive.LocalMachine, Microsoft.Win32.RegistryView.Registry64).CreateSubKey(unKey))
                {
                    k.SetValue("DisplayName", name);
                    k.SetValue("Publisher", "Optimizzzer Tests");
                    k.SetValue("InstallLocation", folder);
                    k.SetValue("UninstallString", removeEntry);
                    k.SetValue("QuietUninstallString", removeEntry);
                }
                var p = win.Programs.List().FirstOrDefault(x => x.Name == name);
                if (p == null) throw new Exception("the test program is not listed");
                if (p.IsGame || ProgramClassifier.IsSystemLike(p)) throw new Exception("the test program is misclassified");
                var r = win.Programs.Uninstall(p, true, System.Threading.CancellationToken.None);
                log("uninstall: removed " + r.Removed + ", silent " + r.Silent + ", exit " + r.ExitCode);
                if (!r.Removed) throw new Exception("uninstall did not remove the entry");
                var left = win.Programs.FindLeftovers(p);
                foreach (var l in left) log("leftover " + l.Confidence + " " + l.Kind + " " + l.Path);
                if (!left.Any(l => l.Kind == LeftoverKind.Folder && l.Path.Equals(folder, StringComparison.OrdinalIgnoreCase) && l.Confidence == Confidence.High)) throw new Exception("install folder not found as leftover");
                if (!left.Any(l => l.Path.Equals(data, StringComparison.OrdinalIgnoreCase))) throw new Exception("AppData folder not found as leftover");
                if (!left.Any(l => l.Kind == LeftoverKind.RegistryKey && l.Path.EndsWith(name))) throw new Exception("settings key not found as leftover");
                if (left.Any(l => l.Path.IndexOf(@"\Windows", StringComparison.OrdinalIgnoreCase) >= 0 && l.Kind == LeftoverKind.Folder)) throw new Exception("a Windows folder was proposed");
                var mine = left.Where(l => l.Path.IndexOf("OptzSelfTest", StringComparison.OrdinalIgnoreCase) >= 0).ToList();
                var results = win.Programs.Delete(mine);
                foreach (var x in results.Where(x => !x.Ok)) log("delete failed: " + x.Item.Path + ": " + x.Error);
                if (results.Any(x => !x.Ok)) throw new Exception("some leftovers could not be deleted");
                if (Directory.Exists(folder) || Directory.Exists(data)) throw new Exception("leftover folders still exist");
                if (!Directory.GetFiles(win.Programs.BackupFolder, "*.reg").Any()) throw new Exception("no .reg backup was written");
                log("leftovers deleted: " + results.Count + "; registry backup in " + win.Programs.BackupFolder);
            });

            check("html report file", () =>
            {
                var path = Path.Combine(ShotsDir, "report.html");
                Directory.CreateDirectory(ShotsDir);
                File.WriteAllText(path, HtmlReport.Build(Lang.Es, state.Ctx.Info, state.LastSession, state.Catalog.ToList(), state.Before, state.After, DateTime.Now));
                log("report " + new FileInfo(path).Length + " bytes");
            });
        }
    }
}
