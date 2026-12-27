// Uji patch 0010: sesudah game ditutup, TDP tidak pernah jatuh ke 3W.
using CommonHelpers;
using PowerControl;
using PowerControl.Helper;
using PowerControl.Menu;

var gagal = 0;

void Harus(string nama, object? hasil, object? harapan)
{
    var ok = Equals(hasil, harapan);
    Console.WriteLine($"{(ok ? "OK    " : "SALAH ")} {nama}: {hasil}{(ok ? "" : $" (harapan {harapan})")}");
    if (!ok) gagal++;
}

var chip = "15W";       // yang benar-benar berlaku di chip
var sibuk = false;      // chip sedang dipakai aplikasi lain
var pilihan = new[] { "3W", "10W", "15W" };

// Bentuk yang sama dengan PowerControl/Options/TDP.cs
var tdp = new MenuItemWithOptions()
{
    Name = "TDP",
    PersistentKey = "TDP",
    PersistOnCreate = false,
    OptionsValues = () => pilihan,
    ResetValue = () => "15W",
    ActiveOption = "?",
    ApplyValue = (s) =>
    {
        if (sibuk || !pilihan.Contains(s)) return null;
        return chip = s;
    }
};
MenuStack.Root.Items.Add(tdp);
MenuStack.Root.Init();
var profil = new ProfilesController();
var id = 0;

void Main(string game)
{
    OSDHelpers.Applications.Instance.Id = ++id;
    OSDHelpers.Applications.Instance.Game = game;
    System.Windows.Forms.Timer.Detak();
}
void Tutup()
{
    OSDHelpers.Applications.Instance.Game = null;
    System.Windows.Forms.Timer.Detak();
    MenuStack.Root.Update();    // menu Power Control dibuka
}

// Kejadian di perangkat: game berprofil 15W dibuka dan ditutup beberapa kali
new ProfileSettings("Coral").SetValue("TDP", "15W");
for (var i = 1; i <= 3; i++)
{
    Main("Coral");
    Harus($"main ke-{i}", chip, "15W");
    Tutup();
    Harus($"  ditutup", chip, "15W");
    Harus($"  menu", tdp.ActiveOption, "15W");
}

new ProfileSettings("Ringan").SetValue("TDP", "10W");
Main("Ringan");
Harus("game 10W", chip, "10W");
Tutup();
Harus("  ditutup: kembali", chip, "15W");

// Pilihan pengguna di luar game tetap menang
tdp.Set("10W", true, true);
Main("Coral");
Harus("pengguna memilih 10W, lalu main", chip, "15W");
Tutup();
Harus("  ditutup: kembali ke pilihan pengguna", chip, "10W");
tdp.Set("3W", true, true);
Main("Coral");
Tutup();
Harus("3W yang dipilih sendiri tetap dihormati", chip, "3W");

// Chip gagal ditulis: menu tidak boleh mengaku 3W
tdp.Set("15W", true, true);
sibuk = true;
tdp.Set("10W", true, true);
sibuk = false;
MenuStack.Root.Update();
Harus("gagal ditulis: menu", tdp.ActiveOption, "?");
Main("Coral");
Tutup();
Harus("  sesudah game berikutnya", chip, "15W");

Console.WriteLine(gagal == 0 ? "Semua uji TDP lolos" : $"{gagal} uji gagal");
return gagal == 0 ? 0 : 1;
