// Pengganti perangkat dan Windows supaya Context.cs dan ProfileSwitcher.cs bisa diuji.
namespace SteamController.Devices
{
    public class Alat : IDisposable
    {
        public void Dispose() { }
        public bool Tick() => true;
        public void BeforeUpdate() { }
        public void Update() { }
        public void Beep() { }
    }
    public class SteamController : Alat { }
    public class Xbox360Controller : Alat { }
    public class DS4Controller : Alat { }
    public class KeyboardController : Alat { }
    public class MouseController : Alat { }
}

namespace SteamController.Helpers { }

namespace SteamController.Managers
{
    public static class SASManager { public static bool Valid => true; }
}

namespace SteamController.Profiles
{
    public class Profile
    {
        public string Name = "";
        public bool IsDesktop;
        public bool Selected(Context c) => c.Enabled;
        public void Run(Context c) { }
    }
}

namespace SteamController
{
    public class Settings
    {
        public static readonly Settings Default = new();
        public bool AutoSwitchProfile { get; set; } = true;
    }
}

namespace System.Windows.Threading
{
    public class Dispatcher
    {
        public static readonly Dispatcher CurrentDispatcher = new();
        public void BeginInvoke(Action a) => a();
    }
}

namespace CommonHelpers
{
    public static class Log
    {
        public static void TraceLine(string f, params object?[] a) { }
        public static void TraceException(string a, object b, Exception e) => throw e;
    }
}
