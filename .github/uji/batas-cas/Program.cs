// Uji logika batas cas (patch 0007) dengan chip baterai tiruan.
using PowerControl.Helpers;

const uint Penuh = 32209;
var gagal = 0;

void Harus(string nama, object? hasil, object? harapan)
{
    var ok = Equals(hasil, harapan);
    Console.WriteLine($"{(ok ? "OK    " : "SALAH ")} {nama}: {hasil}{(ok ? "" : $" (harapan {harapan})")}");
    if (!ok) gagal++;
}

// Chip mulai mengisi kalau baterai <= batas - selisih, dan berhenti di batas.
// Mengembalikan persen akhir, persen tertinggi, batas akhir, dan jumlah penulisan.
(double akhir, double puncak, int batas, int tulis) Jalankan(ChargeTopUp t, double persen, int batas,
    int selisih, double jam, double persenPerJam = 27, Func<double, bool>? ac = null, Func<double, bool>? boleh = null)
{
    var mengisi = false; var puncak = persen; var tulis = 0;
    for (var d = 0; d < jam * 3600; d += 20)
    {
        var colok = ac?.Invoke(d / 3600.0) ?? true;
        if (!colok || persen >= batas) mengisi = false;
        else if (persen <= batas - selisih) mengisi = true;
        persen += (!colok ? -20 : mengisi ? persenPerJam : -0.05) * 20 / 3600;
        puncak = Math.Max(puncak, persen);
        var nilai = t.Tick(TimeSpan.FromSeconds(d), colok, (uint)(persen / 100 * Penuh), Penuh, boleh?.Invoke(d / 3600.0) ?? true);
        if (nilai is null) continue;
        tulis++;
        batas = nilai.Value;
        t.Written(batas);
    }
    return (persen, puncak, batas, tulis);
}

ChargeTopUp Baru(int batas) { var t = new ChargeTopUp(); t.SetLimit(batas); return t; }
bool Dekat(double nilai, double tujuan) => nilai >= tujuan - 0.6 && nilai <= tujuan + 0.3;

// Kejadian di perangkat: dicolok di 78%, batas 80%
foreach (var selisih in new[] { 3, 5, 7, 12, 20 })
{
    var r = Jalankan(Baru(80), 78, 80, selisih, 4);
    Harus($"78% ke 80% (selisih chip {selisih}): tepat", Dekat(r.akhir, 80), true);
    Harus("  tidak melewati batas", r.puncak <= 80.3, true);
    Harus("  batas kembali 80", r.batas, 80);
}

var biasa = Jalankan(Baru(80), 40, 80, 3, 4);
Harus("40% ke 80% tanpa campur tangan", (Dekat(biasa.akhir, 80), biasa.tulis), (true, 0));
Harus("sudah 90%: tidak disentuh", Jalankan(Baru(80), 90, 80, 3, 4).tulis, 0);
Harus("batas 100%: tidak disentuh", Jalankan(Baru(100), 78, 100, 3, 4).tulis, 0);
Harus("batas belum dipilih: tidak disentuh", Jalankan(Baru(0), 78, 80, 3, 4).tulis, 0);

// Dicolok dua hari: tidak bolak-balik mengisi di sekitar batas
Harus("dua hari dicolok: hanya sekali", Jalankan(Baru(80), 78, 80, 3, 48).tulis, 2);

// Charger dicabut selagi batas dinaikkan
var cabut = Baru(80);
var c = Jalankan(cabut, 76, 80, 6, 0.3, ac: j => j < 0.12);
Harus("dicabut: batas kembali 80", (c.batas, cabut.Raised), (80, 0));

// Tidak ada pengisian sama sekali: menyerah dan batas kembali
var lemah = Jalankan(Baru(80), 78, 80, 3, 3, persenPerJam: 0);
Harus("charger lemah: menyerah, batas kembali", (lemah.batas, lemah.tulis), (80, 5));

// Selama bermain game tidak mulai, sesudahnya baru jalan
Harus("sedang bermain: tidak mulai", Jalankan(Baru(80), 78, 80, 3, 2, boleh: _ => false).tulis, 0);
Harus("selesai bermain: jalan", Dekat(Jalankan(Baru(80), 78, 80, 3, 3, boleh: j => j > 1).akhir, 80), true);

// Aplikasi mati selagi batas dinaikkan: start berikutnya langsung mengembalikan
foreach (var (ac, persen) in new[] { (true, 79u), (true, 95u), (false, 79u) })
{
    var t = new ChargeTopUp(); t.SetInterrupted(80);
    Harus($"dipulihkan sesudah mati (AC={ac}, {persen}%)", t.Tick(TimeSpan.Zero, ac, persen * Penuh / 100, Penuh, false), 80);
    Harus("  diulang kalau gagal ditulis", t.Tick(TimeSpan.FromSeconds(20), ac, persen * Penuh / 100, Penuh, false), 80);
}

// Batas diganti selagi dinaikkan
var ganti = Baru(80); ganti.Written(90); ganti.SetLimit(60);
Harus("batas diganti: ikut pilihan baru", (ganti.Limit, ganti.Raised, ganti.Tick(TimeSpan.Zero, true, 79 * Penuh / 100, Penuh, true)), (60, 0, (int?)null));

Console.WriteLine(gagal == 0 ? "Semua uji batas cas lolos" : $"{gagal} uji gagal");
return gagal == 0 ? 0 : 1;
