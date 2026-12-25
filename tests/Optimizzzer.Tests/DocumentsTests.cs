using System;
using System.IO;
using System.Linq;
using Optimizzzer.Core;
using Optimizzzer.Core.Catalog;
using Optimizzzer.Core.Tools;
using Xunit;

namespace Optimizzzer.Tests
{
    /// <summary>
    /// Leyes de documentos de Shitakoi (docs/LEYES-DOCUMENTOS.md) para el informe HTML y el CSV de
    /// mediciones. Con DOCS_OUT=&lt;carpeta&gt; guarda las muestras para mirarlas como imagen.
    /// </summary>
    public class DocumentsTests
    {
        private static void Save(string name, string text)
        {
            var dir = Environment.GetEnvironmentVariable("DOCS_OUT");
            if (string.IsNullOrEmpty(dir)) return;
            Directory.CreateDirectory(dir);
            File.WriteAllText(Path.Combine(dir, name), text, new System.Text.UTF8Encoding(true));
        }

        private static (string es, string en) Reports()
        {
            var sys = new FakeSystem().WithDefaults(TweakCatalog.All);
            var engine = new TweakEngine(sys.Context, new MemoryJournalStore());
            var session = engine.Apply(TweakCatalog.All.Take(8).ToList(), new ApplyOptions());
            var before = new Measurement { BootMs = 38200, MemoryUsedMb = 6120, Processes = 182, RunningServices = 121, StartupItems = 9, SystemDriveFreeMb = 41200 };
            var after = new Measurement { BootMs = 31500, MemoryUsedMb = 5480, Processes = 158, RunningServices = 104, StartupItems = 4, SystemDriveFreeMb = 46850 };
            var when = new DateTime(2026, 12, 25, 10, 30, 0);
            return (HtmlReport.Build(Lang.Es, sys.Info, session, TweakCatalog.All.ToList(), before, after, when),
                    HtmlReport.Build(Lang.En, sys.Info, session, TweakCatalog.All.ToList(), before, after, when));
        }

        [Fact]
        public void Report_follows_the_document_laws()
        {
            var (es, en) = Reports();
            Save("informe.html", es);
            Save("report-en.html", en);
            foreach (var html in new[] { es, en })
            {
                // Lo importante primero: un resumen con cuántos cambios se aplicaron.
                Assert.Contains("class=\"summary\"", html);
                // Números a la derecha y con su cambio escrito.
                Assert.Contains("class=\"num\"", html);
                // Se imprime bien en A4 y en claro.
                Assert.Contains("@page{size:A4", html);
                Assert.Contains("@media print", html);
                Assert.Contains("Shitakoi", html);
            }
            Assert.Contains("-6,7 s", es); // arranque: 38,2 s -> 31,5 s
        }

        [Fact]
        public void Summary_counts_blocked_apart_from_failed()
        {
            var sys = new FakeSystem().WithDefaults(TweakCatalog.All);
            var engine = new TweakEngine(sys.Context, new MemoryJournalStore());
            var session = engine.Apply(TweakCatalog.All.Take(3).ToList(), new ApplyOptions());
            session.Entries[0].Result = EntryResult.Blocked.ToString();
            var html = HtmlReport.Build(Lang.Es, sys.Info, session, TweakCatalog.All.ToList(), null, null, DateTime.Now);
            Assert.Contains("<b>1</b> protegidos por Windows", html);
            Assert.Contains("<b>0</b> con error", html);
        }

        [Fact]
        public void Csv_opens_in_spanish_excel()
        {
            var a = new Measurement { TakenUtc = "2026-12-25T10:00:00Z", Label = "antes", BootMs = 35200, MemoryUsedMb = 4000 };
            var b = new Measurement { TakenUtc = "2026-12-25T11:00:00Z", Label = "después, reinicio", BootMs = 30100 };
            var es = MeasurementCompare.ToCsv(new[] { a, b }, Lang.Es);
            var en = MeasurementCompare.ToCsv(new[] { a, b }, Lang.En);
            Save("mediciones.csv", es);
            var lines = es.Split(new[] { "\r\n" }, StringSplitOptions.RemoveEmptyEntries);
            // Excel en español separa con punto y coma y usa coma decimal.
            Assert.StartsWith("Fecha;Etiqueta;", lines[0]);
            Assert.Contains(";35,2;", lines[1]);
            Assert.Contains("\"después, reinicio\"", lines[2]);
            Assert.StartsWith("Date,Label,", en);
        }
    }
}
