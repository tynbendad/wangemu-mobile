#pragma once
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

void emu_init(void);
void emu_step(int ms);
const uint8_t* emu_get_crt_state(int* cols, int* rows, int* curs_x, int* curs_y, int* ding_count);
const uint8_t* get_chargen_ptr(void);
void set_turbo(int enabled);
void set_speed_mode(int mode);
void trigger_reset(int hard_reset);
void send_keystroke(int keycode);
int mount_disk(int drive, const char* filename);
void flush_disk(int drive);
void eject_disk(int drive);

#ifdef __cplusplus
}
#endif
