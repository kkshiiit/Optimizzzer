using System;
using System.IO;

namespace Optimizzzer.PsGen
{
    /// <summary>
    /// Writes ps/optimizzzer.ps1 from the hand-written modules in ps/src and the catalog in Core.
    /// Usage: dotnet run --project tools/Optimizzzer.PsGen [repo root]
    /// </summary>
    public static class Program
    {
        public static int Main(string[] args)
        {
            try
            {
                var root = args.Length > 0 ? args[0] : PsBuilder.FindRepoRoot(AppContext.BaseDirectory) ?? Directory.GetCurrentDirectory();
                var text = PsBuilder.Build(root);
                var path = Path.Combine(root, "ps", "optimizzzer.ps1");
                File.WriteAllText(path, text, new System.Text.UTF8Encoding(true));
                Console.WriteLine("Wrote " + path + " (" + text.Length / 1024 + " KB)");
                return 0;
            }
            catch (Exception ex)
            {
                Console.Error.WriteLine(ex.Message);
                return 1;
            }
        }
    }
}
