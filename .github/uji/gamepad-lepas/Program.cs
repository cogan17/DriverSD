// Uji patch 0008: tombol gamepad tiruan dilepas saat pindah ke profil Desktop.
using Nefarius.ViGEm.Client.Targets;
using Nefarius.ViGEm.Client.Targets.Xbox360;
using SteamController;
using SteamController.Devices;

var gagal = 0;

void Harus(string nama, object? hasil, object? harapan)
{
    var ok = Equals(hasil, harapan);
    Console.WriteLine($"{(ok ? "OK    " : "SALAH ")} {nama}: {hasil}{(ok ? "" : $" (harapan {harapan})")}");
    if (!ok) gagal++;
}

foreach (var tetap in new[] { true, false })
{
    Settings.Default.KeepX360AlwaysConnected = tetap;
    var x = new Xbox360Controller();
    x.Tick();
    var game = IXbox360Controller.Terakhir;

    void Desktop() { x.BeforeUpdate(); x.Update(); }
    void X360(bool start, short stik)
    {
        x.BeforeUpdate();
        x.Connected = true;
        x[Xbox360Button.Start] = start;
        x[Xbox360Axis.LeftThumbX] = stik;
        x.Update();
    }

    Console.WriteLine($"KeepX360AlwaysConnected={tetap}");
    X360(true, 0);
    X360(true, 9000);
    Harus("profil X360: tombol sampai ke game", game.DilihatGame, "LeftThumbX+Start");
    Desktop();
    Harus("pindah ke Desktop: semua dilepas", game.DilihatGame, "");
    Harus("gamepad tersambung", game.Tersambung, tetap);
    var kiriman = game.Kiriman;
    for (var i = 0; i < 100; i++) Desktop();
    Harus("selama di Desktop tidak mengirim apa pun", game.Kiriman - kiriman, 0);
    X360(true, 0);
    Harus("kembali ke X360: jalan lagi", game.DilihatGame, "Start");
}

Console.WriteLine(gagal == 0 ? "Semua uji lepas gamepad lolos" : $"{gagal} uji gagal");
return gagal == 0 ? 0 : 1;
