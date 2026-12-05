using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.Encodings.Web;
using System.Text.Json;
using System.Text.RegularExpressions;
using Optimizzzer.Core;
using Optimizzzer.Core.Catalog;
using Optimizzzer.Core.Tools;

namespace Optimizzzer.PsGen
{
    /// <summary>
    /// Builds the PowerShell edition: the modules in ps/src joined in name order, with the catalog exported from Core
    /// as JSON in place of the "#region DATA" marker. The .exe and the script so always offer the same tweaks.
    /// </summary>
    public static class PsBuilder
    {
        public const string DataMarker = "#region DATA (generated)";

        public static string FindRepoRoot(string start)
        {
            var dir = start;
            while (dir != null && !File.Exists(Path.Combine(dir, "Optimizzzer.sln"))) dir = Path.GetDirectoryName(dir);
            return dir;
        }

        public static string Build(string root)
        {
            var src = Path.Combine(root, "ps", "src");
            var files = Directory.GetFiles(src, "*.ps1").OrderBy(f => Path.GetFileName(f), StringComparer.Ordinal).ToList();
            if (files.Count == 0) throw new InvalidOperationException("No modules in " + src);
            var modules = files.Select(f => (Name: Path.GetFileName(f), Text: File.ReadAllText(f).Replace("\r\n", "\n"))).ToList();

            var customIds = CustomTweakIds().ToList();
            var all = string.Concat(modules.Select(m => m.Text));
            var missing = customIds.Where(id => !Regex.IsMatch(all, @"'" + Regex.Escape(id) + @"'\s*=\s*@\{")).ToList();
            if (missing.Count > 0)
                throw new InvalidOperationException("CustomAction without a PowerShell handler in ps/src: " + string.Join(", ", missing));

            var sb = new StringBuilder();
            bool placed = false;
            foreach (var m in modules)
            {
                var text = m.Text.TrimEnd('\n') + "\n";
                if (text.Contains(DataMarker))
                {
                    text = text.Replace(DataMarker, DataMarker + "\n$script:DataJson = @'\n" + DataJson() + "\n'@");
                    placed = true;
                }
                sb.Append(text);
            }
            if (!placed) throw new InvalidOperationException("The data marker '" + DataMarker + "' is missing in ps/src");
            return sb.ToString().Replace("\n", "\r\n");
        }

        /// <summary>Tweaks whose actions are C# code; each needs a hand-written handler keyed by the tweak id.</summary>
        public static IEnumerable<string> CustomTweakIds() =>
            TweakCatalog.All.Where(t => t.Actions.Any(a => Unwrap(a) is CustomAction)).Select(t => t.Id);

        private static TweakAction Unwrap(TweakAction a) => a is OsOnlyAction o ? o.Inner : a;

        private static readonly JsonSerializerOptions Json = new JsonSerializerOptions
        {
            Encoder = JavaScriptEncoder.UnsafeRelaxedJsonEscaping,
            DefaultIgnoreCondition = System.Text.Json.Serialization.JsonIgnoreCondition.WhenWritingNull,
        };

        private static string[] T(Text t) => t == null ? null : new[] { t.Es, t.En };

        /// <summary>
        /// The data block: one JSON object, one list item per line so a diff shows which tweak changed.
        /// No line can start with '@ because every line starts with a bracket, a quote or a space.
        /// </summary>
        public static string DataJson()
        {
            var parts = new List<(string Key, IEnumerable<object> Items)>
            {
                ("categories", Enum.GetValues(typeof(Category)).Cast<Category>().Select(c => (object)new { id = c.ToString(), name = T(CategoryText.Of(c)) })),
                ("tweaks", TweakCatalog.All.Select(Tweak)),
                ("levels", Levels.All.Select(l => (object)new
                {
                    id = l.Level.ToString(), n = (int)l.Level, name = T(l.Name), tagline = T(l.Tagline), what = T(l.What), example = T(l.Example),
                    gains = T(l.Gains), duration = T(l.Duration), confirm2 = l.NeedsSecondConfirmation, adds = l.Adds,
                })),
                ("cleanup", CleanupCatalog.All.Select(c => (object)new
                {
                    id = c.Id, kind = c.Kind.ToString(), title = T(c.Title), desc = T(c.Description), details = T(c.Details), risk = c.Risk.ToString(),
                    folders = c.Folders, pattern = c.Pattern, minAgeHours = c.MinAge.TotalHours, recursive = c.Recursive, selected = c.SelectedByDefault,
                })),
                ("repair", RepairCatalog.All.Select(r => (object)new
                {
                    id = r.Id, title = T(r.Title), desc = T(r.Description), duration = T(r.Duration), reboot = r.NeedsReboot, explorer = r.RestartsExplorer,
                    when = T(r.WhenToUse), what = T(r.WhatItDoes),
                    steps = r.Steps.Select(s => new { file = s.File, args = s.Args, tolerate = s.TolerateExitCode }),
                    cleanup = r.CleanupSteps.Select(s => new { file = s.File, args = s.Args, tolerate = s.TolerateExitCode }),
                })),
                ("dns", DnsCatalog.All.Select(d => (object)new { id = d.Id, name = d.Name, desc = T(d.Description), v4 = d.IPv4, v6 = d.IPv6 })),
                ("serviceGuide", ServiceGuide.All.Select(n => (object)new { name = n.Name, what = T(n.What), advice = n.Advice.ToString(), when = T(n.When) })),
                ("taskGuide", TaskGuide.Rules().Select(r => (object)new { pattern = r.Pattern, nameOnly = r.NameOnly, what = T(r.Note.What), ifOff = T(r.Note.IfOff), estimated = r.Note.Estimated })),
                ("risk", RiskZone.All.Select(i => (object)new
                {
                    id = i.Id, title = T(i.Title), what = T(i.What), lose = T(i.Lose), back = T(i.Back),
                    apply = i.ApplyScript, revert = i.RevertScript, detect = i.DetectScript, link = i.BackLink,
                })),
                ("backgroundApps", GameSession.Known.Select(a => (object)new { exe = a.Exe, name = a.Name })),
            };

            var sb = new StringBuilder("{\n");
            sb.Append("\"pauseNames\": ").Append(JsonSerializer.Serialize(GameSession.PauseNames, Json)).Append(",\n");
            sb.Append("\"wuKey\": ").Append(JsonSerializer.Serialize(GameSession.WuKey, Json)).Append(",\n");
            sb.Append("\"maxPauseDays\": ").Append(UpdatePause.MaxDays).Append(",\n");
            sb.Append("\"highPerformance\": ").Append(JsonSerializer.Serialize(GameSession.HighPerformance, Json)).Append(",\n");
            sb.Append("\"defenderStatus\": ").Append(JsonSerializer.Serialize(RiskZone.DefenderStatusScript, Json)).Append(",\n");
            for (int i = 0; i < parts.Count; i++)
            {
                sb.Append('"').Append(parts[i].Key).Append("\": [\n");
                var items = parts[i].Items.Select(o => JsonSerializer.Serialize(o, o.GetType(), Json)).ToList();
                sb.Append(string.Join(",\n", items));
                sb.Append("\n]").Append(i < parts.Count - 1 ? ",\n" : "\n");
            }
            sb.Append('}');
            return sb.ToString();
        }

        private static object Tweak(Tweak t) => new
        {
            id = t.Id, cat = t.Category.ToString(), risk = t.Risk.ToString(),
            title = T(t.Title), summary = T(t.Summary), why = T(t.Why), downside = T(t.Downside), source = t.Source,
            os = (int)t.Os, minBuild = t.MinBuild, maxBuild = t.MaxBuild == int.MaxValue ? 0 : t.MaxBuild,
            restart = t.Restart.ToString(), impact = t.Impact.ToString(), reversible = t.Reversible,
            hw = Mask(t.HardwareFilter), avoid = Mask(t.AvoidOn),
            actions = t.Actions.Select(Action).ToList(),
        };

        /// <summary>
        /// Hardware conditions are C# lambdas, so they are exported as a truth table: bit n is set when the condition
        /// holds for the PC described by n (1 = laptop, 2 = SSD, 4 = NVIDIA, 8 = AMD). -1 means "every PC".
        /// </summary>
        public static int Mask(Func<ISystemInfo, bool> f)
        {
            if (f == null) return -1;
            int mask = 0;
            for (int n = 0; n < 16; n++)
                if (f(new Probe(n))) mask |= 1 << n;
            return mask == 0xFFFF ? -1 : mask;
        }

        private sealed class Probe : ISystemInfo
        {
            private readonly int _n;
            public Probe(int n) { _n = n; }
            public int Build => 26100;
            public int Ubr => 0;
            public bool IsWin11 => true;
            public string ProductName => "";
            public string DisplayVersion => "";
            public bool IsLaptop => (_n & 1) != 0;
            public bool? SystemDriveIsSsd => (_n & 2) != 0;
            public string CpuName => "";
            public int LogicalProcessors => 8;
            public long TotalMemoryMb => 16384;
            public IList<string> Gpus => new string[0];
            public bool HasNvidia => (_n & 4) != 0;
            public bool HasAmdGpu => (_n & 8) != 0;
            public bool IsVirtualMachine => false;
        }

        private static object Action(TweakAction a)
        {
            int? os = null;
            if (a is OsOnlyAction o) { os = (int)o.Os; a = o.Inner; }
            var d = new Dictionary<string, object>();
            switch (a)
            {
                case RegistryValueAction r:
                    d["k"] = "reg"; d["hive"] = HiveName(r.Hive); d["path"] = r.Path; d["name"] = r.Name;
                    if (r.Value != null) { d["kind"] = r.Value.Kind.ToString(); d["value"] = r.Value.Serialize(); }
                    break;
                case RegistryDeleteKeyAction r: d["k"] = "delkey"; d["hive"] = HiveName(r.Hive); d["path"] = r.Path; break;
                case RegistryCreateKeyAction r: d["k"] = "newkey"; d["hive"] = HiveName(r.Hive); d["path"] = r.Path; break;
                case ServiceStartAction s: d["k"] = "svc"; d["name"] = s.Service; d["mode"] = s.Mode.ToString(); break;
                case ScheduledTaskAction s: d["k"] = "task"; d["path"] = s.TaskPath; d["enabled"] = s.Enabled; break;
                case AppxRemoveAction s: d["k"] = "appx"; d["name"] = s.PackageName; break;
                case SpiAction s: d["k"] = "spi"; d["name"] = s.Name; d["get"] = s.GetAction; d["set"] = s.SetAction; d["ui"] = s.ViaUiParam; d["value"] = s.Value; break;
                case DirectXSettingAction s: d["k"] = "dx"; d["key"] = s.Key; d["value"] = s.Value; break;
                case CurrentVersionPinAction _: d["k"] = "pinver"; d["path"] = PinPath(a); break;
                case CustomAction c: d["k"] = "custom"; d["reversible"] = c.Reversible; break;
                default: throw new InvalidOperationException("Action type without PowerShell export: " + a.GetType().Name);
            }
            d["desc"] = new[] { a.Describe(Lang.Es), a.Describe(Lang.En) };
            if (os != null) d["os"] = os.Value;
            return d;
        }

        private static string PinPath(TweakAction a)
        {
            // "HKLM\<path>\TargetReleaseVersionInfo = ..." is the only public trace of the path.
            var s = a.Describe(Lang.En);
            var start = "HKLM\\".Length;
            return s.Substring(start, s.IndexOf("\\TargetReleaseVersionInfo", StringComparison.Ordinal) - start);
        }

        private static string HiveName(Hive h)
        {
            switch (h)
            {
                case Hive.LocalMachine: return "HKLM";
                case Hive.CurrentUser: return "HKCU";
                case Hive.ClassesRoot: return "HKCR";
                default: return "HKU";
            }
        }
    }
}
