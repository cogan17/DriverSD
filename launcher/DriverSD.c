/*
 * DriverSD launcher: EXE sekali klik yang menjalankan Install-SD.ps1.
 *
 * Script PowerShell ditanam di dalam EXE (script.h, dibuat oleh build.sh),
 * ditulis ke file sementara, dijalankan dengan Windows PowerShell 5.1,
 * lalu dihapus. Hak Administrator diminta lewat manifest (UAC).
 * Build dengan -DHANYA_TOOLS untuk varian "Steam Deck Tools saja".
 */
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <stdio.h>
#include <wchar.h>
#include "script.h"

#define CMD_MAX 32768

/* Diisi build.sh dari $SdtTag di Install-SD.ps1. */
#ifndef VERSI
#define VERSI L"build lokal"
#endif

static void tunggu_enter(void)
{
    wprintf(L"\nTekan Enter untuk menutup jendela ini...");
    fflush(stdout);
    FlushConsoleInputBuffer(GetStdHandle(STD_INPUT_HANDLE));
    getwchar();
}

static int gagal(const wchar_t *pesan)
{
    fwprintf(stderr, L"DriverSD: %ls (kode Windows %lu)\n", pesan, GetLastError());
    tunggu_enter();
    return 1;
}

/* Tambahkan satu argumen ke baris perintah dengan aturan kutip CommandLineToArgvW. */
static int tambah_arg(wchar_t *cmd, size_t cap, const wchar_t *arg)
{
    size_t n = wcslen(cmd);
    if (n + 4 >= cap) return 0;
    cmd[n++] = L' ';
    cmd[n++] = L'"';
    for (const wchar_t *p = arg; ; p++) {
        size_t garis = 0;
        while (*p == L'\\') { garis++; p++; }
        size_t ulang = (*p == L'\0') ? garis * 2 : (*p == L'"') ? garis * 2 + 1 : garis;
        if (n + ulang + 3 >= cap) return 0;
        for (size_t i = 0; i < ulang; i++) cmd[n++] = L'\\';
        if (*p == L'\0') break;
        cmd[n++] = *p;
    }
    cmd[n++] = L'"';
    cmd[n] = L'\0';
    return 1;
}

int wmain(int argc, wchar_t **argv)
{
    SetConsoleTitleW(L"DriverSD " VERSI);

    /* Path lengkap powershell.exe, supaya tidak bisa dibajak lewat PATH. */
    wchar_t ps[MAX_PATH];
    UINT n = GetSystemDirectoryW(ps, MAX_PATH);
    if (n == 0 || n + 40 >= MAX_PATH) return gagal(L"Folder System32 tidak ditemukan");
    wcscat(ps, L"\\WindowsPowerShell\\v1.0\\powershell.exe");
    if (GetFileAttributesW(ps) == INVALID_FILE_ATTRIBUTES) return gagal(L"Windows PowerShell tidak ditemukan");

    /* Tulis script ke file sementara yang unik. */
    wchar_t dir[MAX_PATH], file[MAX_PATH];
    DWORD d = GetTempPathW(MAX_PATH, dir);
    if (d == 0 || d + 40 >= MAX_PATH) return gagal(L"Folder sementara tidak ditemukan");
    if (_snwprintf(file, MAX_PATH, L"%lsDriverSD-%lu-%lu.ps1", dir, GetCurrentProcessId(), GetTickCount()) < 0)
        return gagal(L"Path sementara terlalu panjang");
    file[MAX_PATH - 1] = L'\0';

    HANDLE h = CreateFileW(file, GENERIC_WRITE, 0, NULL, CREATE_NEW, FILE_ATTRIBUTE_TEMPORARY, NULL);
    if (h == INVALID_HANDLE_VALUE) return gagal(L"Tidak bisa membuat file sementara");
    DWORD tertulis = 0;
    BOOL ok = WriteFile(h, SCRIPT_PS1, (DWORD)SCRIPT_PS1_LEN, &tertulis, NULL);
    CloseHandle(h);
    if (!ok || tertulis != SCRIPT_PS1_LEN) {
        DeleteFileW(file);
        return gagal(L"Tidak bisa menulis file sementara");
    }

    /* Beri tahu script di mana EXE ini berada, untuk mencari folder "offline". */
    static wchar_t asal[CMD_MAX];
    DWORD a = GetModuleFileNameW(NULL, asal, CMD_MAX);
    wchar_t *akhir = (a > 0 && a < CMD_MAX) ? wcsrchr(asal, L'\\') : NULL;
    if (akhir) akhir[1] = L'\0';
    SetEnvironmentVariableW(L"DRIVERSD_DIR", akhir ? asal : NULL);

    /* Susun baris perintah. */
    static wchar_t cmd[CMD_MAX];
    cmd[0] = L'\0';
    int ok_cmd = tambah_arg(cmd, CMD_MAX, ps);
    const wchar_t *tetap[] = { L"-NoLogo", L"-NoProfile", L"-ExecutionPolicy", L"Bypass", L"-File" };
    for (size_t i = 0; ok_cmd && i < sizeof tetap / sizeof *tetap; i++) ok_cmd = tambah_arg(cmd, CMD_MAX, tetap[i]);
    if (ok_cmd) ok_cmd = tambah_arg(cmd, CMD_MAX, file);
#ifdef HANYA_TOOLS
    if (ok_cmd) ok_cmd = tambah_arg(cmd, CMD_MAX, L"-HanyaTools");
#endif
#ifdef HANYA_ADRENALIN
    if (ok_cmd) ok_cmd = tambah_arg(cmd, CMD_MAX, L"-HanyaAdrenalin");
#endif
    for (int i = 1; ok_cmd && i < argc; i++) ok_cmd = tambah_arg(cmd, CMD_MAX, argv[i]);
    if (!ok_cmd) {
        DeleteFileW(file);
        SetLastError(ERROR_BUFFER_OVERFLOW);
        return gagal(L"Argumen terlalu panjang");
    }

    STARTUPINFOW si;
    PROCESS_INFORMATION pi;
    ZeroMemory(&si, sizeof si);
    ZeroMemory(&pi, sizeof pi);
    si.cb = sizeof si;
    /* cmd + 1: lewati spasi pertama yang ditambahkan tambah_arg. */
    if (!CreateProcessW(ps, cmd + 1, NULL, NULL, FALSE, 0, NULL, NULL, &si, &pi)) {
        DeleteFileW(file);
        return gagal(L"Tidak bisa menjalankan PowerShell");
    }
    WaitForSingleObject(pi.hProcess, INFINITE);
    DWORD kode = 1;
    GetExitCodeProcess(pi.hProcess, &kode);
    CloseHandle(pi.hThread);
    CloseHandle(pi.hProcess);
    DeleteFileW(file);

    tunggu_enter();
    return (int)kode;
}
