#include <cstdio>
#include <cstdarg>
#include <cstdint>
#include <memory>
#include "system2200.h"
#include "Terminal.h"
#include "Ui.h"
#include "UiCrt_Charset.h"
#include "SysCfgState.h"
#include "IoCardDisk.h"

#if defined(_WIN32)
  #define FFI_EXPORT extern "C" __declspec(dllexport)
#else
  #define FFI_EXPORT extern "C" __attribute__((visibility("default"))) __attribute__((used))
#endif

class CrtFrame {};
class PrinterFrame {};

struct TermInfo {
    int io_addr;
    int term_num;
    int screen_type;
    crt_state_t *crt_state;
};

static TermInfo g_term = {0, 0, 0, nullptr};
static int g_speed_mode = 0; // 0 = 1x Realtime, 1 = 2x Speed, 2 = Turbo
static int g_ding_count = 0;

// ---- UI Interface Implementations ----

std::shared_ptr<CrtFrame> UI_displayInit(int screen_type, int io_addr, int term_num, crt_state_t *crt_state) {
    g_term.screen_type = screen_type;
    g_term.io_addr = io_addr;
    g_term.term_num = term_num;
    g_term.crt_state = crt_state;
    return std::make_shared<CrtFrame>();
}

void UI_displayDestroy(CrtFrame *wnd) {
    g_term.crt_state = nullptr;
}

void UI_displayDing(CrtFrame *wnd) {
    g_ding_count++;
}

void UI_setSimSeconds(unsigned long seconds, float relative_speed) {}
void UI_diskEvent(int slot, int drive) {}

std::shared_ptr<PrinterFrame> UI_printerInit(int io_addr) {
    return std::make_shared<PrinterFrame>();
}

void UI_printerDestroy(PrinterFrame *wnd) {}
void UI_printerChar(PrinterFrame *wnd, uint8 byte) {}
void UI_systemConfigDlg() {}
void UI_configureCard(IoCard::card_t card_type, CardCfgState *cfg) {}

void UI_error(const char *fmt, ...) {
    va_list args;
    va_start(args, fmt);
    vfprintf(stderr, fmt, args);
    va_end(args);
}

void UI_warn(const char *fmt, ...) {
    va_list args;
    va_start(args, fmt);
    vfprintf(stderr, fmt, args);
    va_end(args);
}

void UI_info(const char *fmt, ...) {
    va_list args;
    va_start(args, fmt);
    vfprintf(stdout, fmt, args);
    va_end(args);
}

bool UI_confirm(const char *fmt, ...) {
    return true;
}

// ---- Dart FFI Exports ----

FFI_EXPORT void emu_init() {
    system2200::initialize();

    SysCfgState cfg;
    cfg.setDefaults();
    cfg.setCpuType(Cpu2200::CPUTYPE_2200T);
    system2200::setConfig(cfg);

    system2200::reset(true);
}

FFI_EXPORT void emu_step(int ms) {
    int effective_ms = ms;
    if (g_speed_mode == 1) {
        effective_ms = ms * 2;
    } else if (g_speed_mode >= 2) {
        effective_ms = 200;
    }
    system2200::emulateTimeslice(effective_ms);
}

FFI_EXPORT const uint8_t* emu_get_crt_state(int* cols, int* rows, int* curs_x, int* curs_y, int* ding_count) {
    if (ding_count) *ding_count = g_ding_count;
    if (!g_term.crt_state) {
        if (cols) *cols = 0;
        if (rows) *rows = 0;
        if (curs_x) *curs_x = 0;
        if (curs_y) *curs_y = 0;
        return nullptr;
    }
    if (cols) *cols = g_term.crt_state->chars_w;
    if (rows) *rows = (g_term.screen_type == UI_SCREEN_64x16) ? 16 : 24;
    if (curs_x) *curs_x = g_term.crt_state->curs_x;
    if (curs_y) *curs_y = g_term.crt_state->curs_y;
    return reinterpret_cast<const uint8_t*>(g_term.crt_state->display);
}

FFI_EXPORT const uint8_t* get_chargen_ptr() {
    return reinterpret_cast<const uint8_t*>(chargen);
}

FFI_EXPORT void set_speed_mode(int mode) {
    g_speed_mode = mode;
    bool realtime = (g_speed_mode == 0);
    system2200::regulateCpuSpeed(realtime);
    system2200::setDiskRealtime(realtime);
}

FFI_EXPORT void set_turbo(int enabled) {
    set_speed_mode(enabled ? 2 : 0);
}

FFI_EXPORT void trigger_reset(int hard_reset) {
    system2200::reset(hard_reset != 0);
}

FFI_EXPORT void send_keystroke(int keycode) {
    system2200::dispatchKeystroke(0x01, g_term.term_num, keycode);
}

FFI_EXPORT int mount_disk(int drive, const char* filename) {
    int slot = -1;
    if (!system2200::findDiskController(0, &slot)) {
        return 0;
    }
    if (IoCardDisk::wvdDriveStatus(slot, drive) & IoCardDisk::WVD_STAT_DRIVE_OCCUPIED) {
        IoCardDisk::wvdFlush(slot, drive);
        IoCardDisk::wvdRemoveDisk(slot, drive);
    }
    return IoCardDisk::wvdInsertDisk(slot, drive, filename) ? 1 : 0;
}

FFI_EXPORT void flush_disk(int drive) {
    int slot = -1;
    if (system2200::findDiskController(0, &slot) &&
        (IoCardDisk::wvdDriveStatus(slot, drive) & IoCardDisk::WVD_STAT_DRIVE_OCCUPIED)) {
        IoCardDisk::wvdFlush(slot, drive);
    }
}

FFI_EXPORT void eject_disk(int drive) {
    int slot = -1;
    if (system2200::findDiskController(0, &slot) &&
        (IoCardDisk::wvdDriveStatus(slot, drive) & IoCardDisk::WVD_STAT_DRIVE_OCCUPIED)) {
        IoCardDisk::wvdFlush(slot, drive);
        IoCardDisk::wvdRemoveDisk(slot, drive);
    }
}
