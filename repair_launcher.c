#include <windows.h>
#include <shellapi.h>
#include <shlobj.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "payload.h"

/* Writes the embedded batch script to %TEMP%, replacing %~dp0 with the
   folder the .exe lives in, so backups and logs land next to the .exe. */

int wmain(void)
{
    wchar_t exe[MAX_PATH * 2];
    wchar_t dirW[MAX_PATH * 2];
    wchar_t tmp[MAX_PATH * 2];
    wchar_t bat[MAX_PATH * 2];
    wchar_t cmd[MAX_PATH * 4];
    char dirA[MAX_PATH * 4];

    if (!GetModuleFileNameW(NULL, exe, MAX_PATH * 2)) return 1;

    /* Re-launch elevated if needed */
    if (!IsUserAnAdmin()) {
        HINSTANCE r = ShellExecuteW(NULL, L"runas", exe, NULL, NULL, SW_SHOWNORMAL);
        if ((INT_PTR)r <= 32) {
            MessageBoxW(NULL,
                L"Administrator rights are required.\nRight-click the file and choose \"Run as administrator\".",
                L"Offline Infection Repair Tool", MB_ICONWARNING | MB_OK);
            return 1;
        }
        return 0;
    }

    /* Folder of the exe, with trailing backslash */
    wcscpy(dirW, exe);
    wchar_t *slash = wcsrchr(dirW, L'\\');
    if (slash) *(slash + 1) = 0;
    if (!WideCharToMultiByte(CP_ACP, 0, dirW, -1, dirA, sizeof(dirA), NULL, NULL)) return 1;

    /* Build output with %~dp0 replaced */
    const char *needle = "%~dp0";
    size_t nlen = strlen(needle), dlen = strlen(dirA);
    size_t cap = payload_len + 64 * (dlen + 1) + 16;
    char *out = (char *)malloc(cap);
    if (!out) return 1;
    size_t o = 0;
    for (size_t i = 0; i < payload_len;) {
        if (i + nlen <= payload_len && memcmp(payload + i, needle, nlen) == 0) {
            if (o + dlen + 1 >= cap) { free(out); return 1; }
            memcpy(out + o, dirA, dlen);
            o += dlen;
            i += nlen;
        } else {
            if (o + 2 >= cap) { free(out); return 1; }
            out[o++] = (char)payload[i++];
        }
    }

    GetTempPathW(MAX_PATH * 2, tmp);
    swprintf(bat, MAX_PATH * 2, L"%lsInfectionRepair_%lu.bat", tmp, (unsigned long)GetTickCount());

    FILE *f = _wfopen(bat, L"wb");
    if (!f) { free(out); return 1; }
    fwrite(out, 1, o, f);
    fclose(f);
    free(out);

    swprintf(cmd, MAX_PATH * 4, L"\"\"%ls\"\"", bat);
    _wsystem(cmd);

    DeleteFileW(bat);
    return 0;
}
