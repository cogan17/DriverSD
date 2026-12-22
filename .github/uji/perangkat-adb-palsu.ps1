# Dipakai workflow: buat perangkat ROOT\ANDROIDUSBDEVICECLASS\xxxx seperti yang
# ditinggalkan installer ADB lama, supaya pembersihannya bisa diuji di runner.
$ErrorActionPreference = 'Stop'
Add-Type -TypeDefinition @'
using System; using System.ComponentModel; using System.Runtime.InteropServices; using System.Text;
public static class Palsu {
  [StructLayout(LayoutKind.Sequential)] struct Info { public int Size; public Guid Class; public uint Inst; public IntPtr R; }
  [DllImport("setupapi.dll", SetLastError=true)] static extern IntPtr SetupDiCreateDeviceInfoList(ref Guid g, IntPtr w);
  [DllImport("setupapi.dll", SetLastError=true, CharSet=CharSet.Unicode)] static extern bool SetupDiCreateDeviceInfoW(IntPtr s, string n, ref Guid g, string d, IntPtr w, int f, ref Info i);
  [DllImport("setupapi.dll", SetLastError=true, CharSet=CharSet.Unicode)] static extern bool SetupDiSetDeviceRegistryPropertyW(IntPtr s, ref Info i, int p, byte[] b, int n);
  [DllImport("setupapi.dll", SetLastError=true)] static extern bool SetupDiCallClassInstaller(int f, IntPtr s, ref Info i);
  [DllImport("setupapi.dll", SetLastError=true)] static extern bool SetupDiDestroyDeviceInfoList(IntPtr s);
  public static void Buat(string hwid) {
    Guid g = new Guid("3F966BD9-FA04-4ec5-991C-D326973B5128");
    IntPtr s = SetupDiCreateDeviceInfoList(ref g, IntPtr.Zero);
    if (s == new IntPtr(-1)) throw new Win32Exception();
    try {
      Info i = new Info(); i.Size = Marshal.SizeOf(typeof(Info));
      if (!SetupDiCreateDeviceInfoW(s, "ANDROIDUSBDEVICECLASS", ref g, null, IntPtr.Zero, 1, ref i)) throw new Win32Exception();
      byte[] b = Encoding.Unicode.GetBytes(hwid + "\0\0");
      if (!SetupDiSetDeviceRegistryPropertyW(s, ref i, 1, b, b.Length)) throw new Win32Exception();
      if (!SetupDiCallClassInstaller(0x19, s, ref i)) throw new Win32Exception();
    } finally { SetupDiDestroyDeviceInfoList(s); }
  }
}
'@
[Palsu]::Buat('USB\VID_18D1&PID_4EE0')
[Palsu]::Buat('USB\VID_18D1&PID_4EE2&MI_01')
