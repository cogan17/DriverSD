// Uji patch 0009: profil pilihan pengguna tidak ditimpa deteksi game.
using SteamController;
using SteamController.Managers;
using SteamController.Profiles;

var gagal = 0;

void Harus(string nama, object? hasil, object? harapan)
{
    var ok = Equals(hasil, harapan);
    Console.WriteLine($"{(ok ? "OK    " : "SALAH ")} {nama}: {hasil}{(ok ? "" : $" (harapan {harapan})")}");
    if (!ok) gagal++;
}

Context Baru()
{
    var c = new Context()
    {
        Profiles = { new Profile { Name = "Desktop", IsDesktop = true }, new Profile { Name = "X360" } },
        Managers = { new ProfileSwitcher() }
    };
    c.SelectDefault = () => c.SelectProfile("Desktop", true);
    c.BackToDefault();
    c.Tick();
    return c;
}

string Game(Context c, bool jalan)
{
    c.State.RTSSInForeground = jalan;
    c.Tick();
    return c.CurrentProfile!.Name;
}

void Pilih(Context c, string nama) { if (c.SelectProfile(nama)) c.UserPicked(); }

Settings.Default.AutoSwitchProfile = true;
var a = Baru();
Harus("bawaan, game dibuka", Game(a, true), "X360");
Harus("bawaan, game ditutup", Game(a, false), "Desktop");
Harus("bawaan, game dibuka lagi", Game(a, true), "X360");

Pilih(a, "Desktop");
Harus("pilih Desktop di tengah game", a.CurrentProfile!.Name, "Desktop");
Harus("  pindah ke jendela lain", Game(a, false), "Desktop");
Harus("  kembali ke game: tetap Desktop", Game(a, true), "Desktop");

Pilih(a, "X360");
Harus("pilih X360 lagi", a.CurrentProfile!.Name, "X360");
Harus("  game ditutup: otomatis jalan lagi", Game(a, false), "Desktop");
Harus("  game dibuka: otomatis jalan lagi", Game(a, true), "X360");

var b = Baru();
Pilih(b, "Desktop");
Harus("Desktop dipilih sebelum game dibuka", Game(b, true), "Desktop");

// OPTIONS ditahan: urutan panggilan yang sama dengan ShortcutsProfile
void Options(Context c) { if (!c.SelectNext()) c.BackToDefault(); c.UserPicked(); }
Options(b);
Harus("OPTIONS di Desktop", b.CurrentProfile!.Name, "X360");
Options(b);
Harus("OPTIONS di X360", b.CurrentProfile!.Name, "Desktop");
Game(b, false);
Harus("  game lagi: tetap Desktop", Game(b, true), "Desktop");

Settings.Default.AutoSwitchProfile = false;
var d = Baru();
Harus("AutoSwitchProfile=False, game dibuka", Game(d, true), "Desktop");
Pilih(d, "X360");
Harus("  pilih X360 manual, game ditutup", Game(d, false), "X360");

Console.WriteLine(gagal == 0 ? "Semua uji pilihan profil lolos" : $"{gagal} uji gagal");
return gagal == 0 ? 0 : 1;
