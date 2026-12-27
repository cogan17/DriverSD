// Pengganti Windows dan RTSS supaya ProfilesController.cs dan menunya bisa diuji.
global using System.Windows.Forms;

namespace System.Windows.Forms
{
    public class Timer
    {
        public static readonly List<Timer> Semua = new();
        public event EventHandler? Tick;
        public int Interval { get; set; }
        public bool Enabled { get; set; }
        public Timer() => Semua.Add(this);
        public void Start() => Enabled = true;
        public void Stop() => Enabled = false;
        public static void Detak() { foreach (var t in Semua.ToList()) if (t.Enabled) t.Tick?.Invoke(t, EventArgs.Empty); }
    }
    public class ToolStripMenuItem
    {
        public string Text = "";
        public bool Checked, Visible;
        public event EventHandler? Click { add { } remove { } }
        public List<ToolStripMenuItem> DropDownItems { get; } = new();
        public ToolStripMenuItem(string text = "") => Text = text;
    }
    public class ContextMenuStrip
    {
        public List<ToolStripMenuItem> Items { get; } = new();
        public event EventHandler? Opening { add { } remove { } }
    }
}

namespace CommonHelpers
{
    public static class Log
    {
        public static void TraceLine(string f, params object?[] a) { }
        public static void TraceException(string a, string b, Exception e) => throw e;
    }
    public static class OSDHelpers
    {
        public class Applications
        {
            public static readonly Applications Instance = new();
            public string? Game;
            public int Id;
            public void Refresh() { }
            public bool FindForeground(out int id, out string nama) { id = Id; nama = Game ?? ""; return Game is not null; }
            public bool IsRunning(int id) => Game is not null && id == Id;
        }
    }
}

namespace ExternalHelpers
{
    public static class DisplayConfig { public static bool? IsInternalConnected => true; }
}

namespace PowerControl
{
    public static class Dispatcher
    {
        public static CancellationTokenSource RunWithDelay(int ms, Action a) { a(); return new(); }
    }
    public static class MenuStack { public static Menu.MenuRoot Root = new(); }
}

namespace PowerControl.Options
{
    public static class Profiles { public static ProfilesController? Controller; }
}

namespace PowerControl.Helper
{
    public class ProfileSettings
    {
        public static readonly Dictionary<string, Dictionary<string, string>> Berkas = new();
        public string ProfileName { get; }
        public ProfileSettings(string nama) => ProfileName = nama;
        public bool Exists => Berkas.ContainsKey(ProfileName);
        public string? GetValue(string k) => Exists && Berkas[ProfileName].TryGetValue(k, out var v) ? v : null;
        public int GetInt(string k, int d) => d;
        public void SetValue(string k, string v) { TouchFile(); Berkas[ProfileName][k] = v; }
        public void TouchFile() => Berkas.TryAdd(ProfileName, new());
        public void DeleteFile() => Berkas.Remove(ProfileName);
        public void DeleteKey(string k) => Berkas[ProfileName].Remove(k);
    }
}
