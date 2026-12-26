// Pengganti ViGEm supaya Xbox360Controller.cs bisa diuji tanpa drivernya.
namespace Nefarius.ViGEm.Client.Exceptions
{
    public class VigemBusNotFoundException : Exception { }
    public class VigemTargetNotPluggedInException : Exception { }
    public class VigemInvalidTargetException : Exception { }
}

namespace Nefarius.ViGEm.Client.Targets.Xbox360
{
    public sealed record Xbox360Button(string Nama)
    {
        public static readonly Xbox360Button Start = new("Start"), Guide = new("Guide");
        public override string ToString() => Nama;
    }
    public enum Xbox360Axis { LeftThumbX }
    public enum Xbox360Slider { LeftTrigger }
    public class Xbox360FeedbackReceivedEventArgs : EventArgs
    {
        public byte LargeMotor, SmallMotor, LedNumber;
    }
}

namespace Nefarius.ViGEm.Client.Targets
{
    using Nefarius.ViGEm.Client.Targets.Xbox360;

    public delegate void Xbox360FeedbackReceivedEventHandler(object sender, Xbox360FeedbackReceivedEventArgs e);

    public class IXbox360Controller
    {
        public static IXbox360Controller Terakhir = null!;
        private readonly HashSet<string> laporan = new();

        public bool AutoSubmitReport { get; set; }
        public bool Tersambung;
        public int Kiriman;
        public string DilihatGame = "";   // laporan terakhir yang dikirim

#pragma warning disable CS0067
        public event Xbox360FeedbackReceivedEventHandler? FeedbackReceived;
#pragma warning restore CS0067

        public void Connect() { Tersambung = true; DilihatGame = ""; }
        public void Disconnect() { Tersambung = false; DilihatGame = ""; }
        public void ResetReport() => laporan.Clear();
        public void SetButtonState(Xbox360Button b, bool v) { if (v) laporan.Add(b.ToString()); else laporan.Remove(b.ToString()); }
        public void SetAxisValue(Xbox360Axis a, short v) { if (v != 0) laporan.Add(a.ToString()); else laporan.Remove(a.ToString()); }
        public void SetSliderValue(Xbox360Slider s, byte v) { if (v != 0) laporan.Add(s.ToString()); else laporan.Remove(s.ToString()); }
        public void SubmitReport() { Kiriman++; DilihatGame = string.Join("+", laporan.OrderBy(x => x)); }
    }
}

namespace Nefarius.ViGEm.Client
{
    using Nefarius.ViGEm.Client.Targets;

    public sealed class ViGEmClient : IDisposable
    {
        public IXbox360Controller CreateXbox360Controller() => IXbox360Controller.Terakhir = new IXbox360Controller();
        public void Dispose() { }
    }
}

namespace CommonHelpers
{
    public static class Log
    {
        public static void TraceLine(string f, params object?[] a) { }
        public static void TraceException(string a, string b, Exception e) => throw e;
        public static void DebugException(string a, string b, Exception e) { }
    }
}

namespace SteamController
{
    public class Settings
    {
        public static readonly Settings Default = new();
        public bool KeepX360AlwaysConnected { get; set; }
    }
}
