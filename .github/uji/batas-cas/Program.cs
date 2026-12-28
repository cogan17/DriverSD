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
    int selisih, double jam, double persenPerJam = 27, Func<double, bool>? ac = null, Func<double, bool>? boleh = null,
    Func<double, double>? turun = null)
{
    var mengisi = false; var puncak = persen; var tulis = 0;
    for (var d = 0; d < jam * 3600; d += 20)
    {
        var colok = ac?.Invoke(d / 3600.0) ?? true;
        if (!colok || persen >= batas) mengisi = false;
        else if (persen <= batas - selisih) mengisi = true;
        persen += (!colok ? -20 : mengisi ? persenPerJam : -(turun?.Invoke(d / 3600.0) ?? 0.05)) * 20 / 3600;
        puncak = Math.Max(puncak, persen);
        var nilai = t.Tick(TimeSpan.FromSeconds(d), colok, (uint)(persen / 100 * Penuh), Penuh, mengisi, boleh?.Invoke(d / 3600.0) ?? true);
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
Harus("charger lemah: menyerah, batas kembali", (lemah.batas, lemah.tulis), (80, 4));

// Kejadian di perangkat 28 Desember: 89,7% dengan batas 90%, lalu bermain 3 jam sambil dicolok
// (baterai turun ke 85%), lalu selesai. Dulu baterai tertahan di 85%.
double Main(double j) => j is > 1 and < 4 ? 4.7 / 3 : 0.05;
var tahan = Jalankan(Baru(90), 89.7, 90, 11, 4, boleh: j => j is <= 1 or >= 4, turun: Main);
Harus("89,7% lalu bermain: turun dan belum disentuh", (tahan.akhir < 85.5, tahan.tulis), (true, 0));
var lanjut = Jalankan(Baru(90), 89.7, 90, 11, 6, boleh: j => j is <= 1 or >= 4, turun: Main);
Harus("  selesai bermain: naik ke 90%", (Dekat(lanjut.akhir, 90), lanjut.puncak <= 90.3, lanjut.batas), (true, true, 90));
Harus("  langsung ke batas yang memulai pengisian", lanjut.tulis, 2);

// Menyerah di 78%, lalu baterai turun lagi selagi dicolok: dicoba lagi, tapi tidak terus-menerus
Harus("menyerah lalu diam dua hari: tidak diulang", Jalankan(Baru(80), 78, 80, 40, 48, turun: _ => 0).tulis, 4);
Harus("menyerah lalu turun 4%: dicoba sekali lagi", Jalankan(Baru(80), 78, 80, 40, 8, turun: j => j < 4 ? 1 : 0).tulis, 8);

// Layar utama Windows: menunggu semenit kalau baterai melapor tidak mengisi, 3 menit kalau
// melapor mengisi tapi energinya tidak naik. Batas yang sudah dinaikkan tetap diberi 3 menit.
int Mulai(ChargeTopUp t, int dari, bool mengisi)
{
    for (var d = dari; d < dari + 600; d += 20)
        if (t.Tick(TimeSpan.FromSeconds(d), true, 84 * Penuh / 100, Penuh, mengisi, true) is int n) { t.Written(n); return d - dari; }
    return -1;
}
var utama = Baru(90);
Harus("84% di layar utama: mulai sesudah (detik)", (Mulai(utama, 0, false), utama.Raised), (60, 95));
Harus("  sudah dinaikkan: ditunggu 3 menit", Mulai(utama, 80, false), 180);
Harus("melapor mengisi tapi tidak naik: 3 menit", Mulai(Baru(90), 0, true), 180);

// Selama bermain game tidak mulai, sesudahnya baru jalan
Harus("sedang bermain: tidak mulai", Jalankan(Baru(80), 78, 80, 3, 2, boleh: _ => false).tulis, 0);
Harus("selesai bermain: jalan", Dekat(Jalankan(Baru(80), 78, 80, 3, 3, boleh: j => j > 1).akhir, 80), true);

// Aplikasi mati selagi batas dinaikkan: start berikutnya langsung mengembalikan
foreach (var (ac, persen) in new[] { (true, 79u), (true, 95u), (false, 79u) })
{
    var t = new ChargeTopUp(); t.SetInterrupted(80);
    Harus($"dipulihkan sesudah mati (AC={ac}, {persen}%)", t.Tick(TimeSpan.Zero, ac, persen * Penuh / 100, Penuh, false, false), 80);
    Harus("  diulang kalau gagal ditulis", t.Tick(TimeSpan.FromSeconds(20), ac, persen * Penuh / 100, Penuh, false, false), 80);
}

// Batas diganti selagi dinaikkan
var ganti = Baru(80); ganti.Written(90); ganti.SetLimit(60);
Harus("batas diganti: ikut pilihan baru", (ganti.Limit, ganti.Raised, ganti.Tick(TimeSpan.Zero, true, 79 * Penuh / 100, Penuh, false, true)), (60, 0, (int?)null));

// Bypass (patch 0014): baterai ditahan di persen saat charger dicolok, dengan aturan chip
// yang sama seperti di perangkat (mulai mengisi kalau lebih dari 10% di bawah batas).
(double akhir, double puncak, int tulis) Bypass(ChargeBypass b, double persen, int batas, double jam,
    Func<double, bool> ac, Func<double, double> pakai)
{
    var mengisi = false; var puncak = persen; var tulis = 0;
    for (var d = 0; d < jam * 3600; d += 20)
    {
        var colok = ac(d / 3600.0);
        if (!colok || persen >= batas) mengisi = false;
        else if (persen < batas - 10) mengisi = true;
        persen += (!colok ? -20 : mengisi ? 27 : -pakai(d / 3600.0)) * 20 / 3600;
        if (colok) puncak = Math.Max(puncak, persen);
        if (b.Tick(colok, (uint)(persen / 100 * Penuh), Penuh) is not int n) continue;
        batas = n; tulis++; b.Written(n);
    }
    return (persen, puncak, tulis);
}
ChargeBypass Tahan() { var b = new ChargeBypass(); b.Enable(); return b; }

var diam = Bypass(Tahan(), 72.6, 100, 10, _ => true, _ => 0);
Harus("Bypass 72%: tidak mengisi, ditulis sekali", (diam.akhir < 72.9, diam.tulis), (true, 1));
Harus("Bypass 30%: diisi sampai 50% dulu", Dekat(Bypass(Tahan(), 30, 100, 3, _ => true, _ => 0).akhir, 50), true);
Harus("Bypass 100%: tetap 100", ChargeBypass.GetLevel(Penuh, Penuh), 100);
var turunCas = Bypass(Tahan(), 80, 100, 10, _ => true, _ => 8);
Harus("Bypass charger lemah: tidak pernah habis", (turunCas.akhir > 69, turunCas.puncak < 80.5), (true, true));
var pindah = Bypass(Tahan(), 80, 100, 4, j => j is < 1 or > 2, _ => 0);
Harus("Bypass dicabut di 80%, dicolok di 60%: ditahan di 60%", (Dekat(pindah.akhir, 60), pindah.tulis), (true, 2));
var tidur = Tahan(); tidur.Written(80);
Harus("Bypass sudah menahan: diam", tidur.Tick(true, 60 * Penuh / 100, Penuh), null);
tidur.Reconnect();
Harus("  sesudah sleep: diperiksa lagi", tidur.Tick(true, 61 * Penuh / 100, Penuh), 60);
tidur.Disable();
Harus("  diganti ke batas biasa: berhenti", (tidur.Tick(true, 61 * Penuh / 100, Penuh), tidur.Enabled), ((int?)null, false));

Console.WriteLine(gagal == 0 ? "Semua uji batas cas lolos" : $"{gagal} uji gagal");
return gagal == 0 ? 0 : 1;
