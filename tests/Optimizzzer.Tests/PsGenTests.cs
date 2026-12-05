using System;
using System.IO;
using System.Linq;
using System.Text.Json;
using Optimizzzer.Core;
using Optimizzzer.Core.Catalog;
using Optimizzzer.PsGen;
using Xunit;

namespace Optimizzzer.Tests
{
    public class PsGenTests
    {
        private static string Root()
        {
            var root = PsBuilder.FindRepoRoot(AppContext.BaseDirectory);
            Assert.NotNull(root);
            return root;
        }

        [Fact]
        public void GeneratedScriptIsCurrent()
        {
            var root = Root();
            var path = Path.Combine(root, "ps", "optimizzzer.ps1");
            var text = PsBuilder.Build(root);
            if (Environment.GetEnvironmentVariable("OPTIMIZZZER_WRITE_SCRIPTS") == "1") File.WriteAllText(path, text, new System.Text.UTF8Encoding(true));
            // Run "dotnet run --project tools/Optimizzzer.PsGen" after changing the catalog or ps/src.
            Assert.Equal(text, File.ReadAllText(path));
            Assert.Equal(new byte[] { 0xEF, 0xBB, 0xBF }, File.ReadAllBytes(path).Take(3).ToArray());
        }

        [Fact]
        public void EveryCustomActionHasAPowerShellHandler()
        {
            var ids = PsBuilder.CustomTweakIds().ToList();
            Assert.NotEmpty(ids);
            var src = string.Concat(Directory.GetFiles(Path.Combine(Root(), "ps", "src"), "*.ps1").Select(File.ReadAllText));
            foreach (var id in ids) Assert.Contains("'" + id + "' = @{", src);
        }

        [Fact]
        public void ExportedTweaksAndLevelsMatchTheCatalog()
        {
            using var doc = JsonDocument.Parse(PsBuilder.DataJson());
            var tweaks = doc.RootElement.GetProperty("tweaks").EnumerateArray().ToList();
            Assert.Equal(TweakCatalog.All.Count, tweaks.Count);
            foreach (var t in tweaks)
                foreach (var f in new[] { "title", "summary", "why", "downside" })
                {
                    var pair = t.GetProperty(f);
                    Assert.Equal(2, pair.GetArrayLength());
                    var es = string.IsNullOrWhiteSpace(pair[0].GetString());
                    var en = string.IsNullOrWhiteSpace(pair[1].GetString());
                    // Title and summary are always there; why and downside may be empty, but then in both languages.
                    Assert.True(es == en, t.GetProperty("id").GetString() + " " + f + ": ES and EN differ");
                    if (f == "title" || f == "summary") Assert.False(es, t.GetProperty("id").GetString() + " " + f);
                }
            var levels = doc.RootElement.GetProperty("levels").EnumerateArray().ToList();
            Assert.Equal(Levels.All.Count, levels.Count);
            for (int i = 0; i < levels.Count; i++)
                Assert.Equal(Levels.All[i].Adds, levels[i].GetProperty("adds").EnumerateArray().Select(x => x.GetString()).ToArray());
        }

        [Fact]
        public void HardwareConditionsBecomeTruthTables()
        {
            Assert.Equal(-1, PsBuilder.Mask(null));
            Assert.Equal(-1, PsBuilder.Mask(i => true));
            // Desktop only: every combination without the laptop bit (1).
            var desktop = PsBuilder.Mask(i => !i.IsLaptop);
            for (int n = 0; n < 16; n++) Assert.Equal((n & 1) == 0, (desktop & (1 << n)) != 0);
            var gpu = PsBuilder.Mask(i => i.HasNvidia || i.HasAmdGpu);
            Assert.True((gpu & (1 << 4)) != 0);
            Assert.True((gpu & (1 << 8)) != 0);
            Assert.True((gpu & 1) == 0);
        }

        [Fact]
        public void TextHasNoEmDashesAndTheBootstrapIsAscii()
        {
            var root = Root();
            Assert.DoesNotContain("—", PsBuilder.DataJson());
            foreach (var f in Directory.GetFiles(Path.Combine(root, "ps", "src"), "*.ps1"))
                Assert.DoesNotContain("—", File.ReadAllText(f));
            Assert.DoesNotContain("—", File.ReadAllText(Path.Combine(root, "site", "index.html")));
            // irm decodes the page without a charset in Windows PowerShell 5.1: plain ASCII is read the same everywhere.
            var run = File.ReadAllText(Path.Combine(root, "site", "run", "index.html"));
            Assert.True(run.All(c => c < 128), "site/run/index.html must be ASCII");
            foreach (var placeholder in new[] { "__URL__", "__SHA256__", "__TAG__" }) Assert.Contains(placeholder, run);
        }
    }
}
