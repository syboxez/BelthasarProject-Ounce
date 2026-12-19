// ounce.h -- the Nintendo Switch 2 host's start (src/ounce.c): where the player's files live on the SD card. docs/SWITCH2.md.
#ifndef CT_OUNCE_H
#define CT_OUNCE_H
#ifdef __cplusplus
extern "C" {
#endif

// The game's data folder is sdmc:/switch/BelthasarOunce/ (CT_DATA_DIR overrides it). The player copies there the
// ct_assets.dat the desktop Belthasar's ROM screen made from their own dump (the tables inside), and optionally
// ct_wide.dat and a battery save ct_sram.srm. Sets CT_SRAM / CT_SETTINGS, makes the folder the working folder, sends
// stdout/stderr to latest.log there, and adds `--assets ct_assets.dat --boot` to a bare start. Returns 0 to go on,
// else the exit status (the data is missing: a text screen said so and waited for +).
int CtSwitchConfigure(int* argc, char*** argv);

#ifdef __cplusplus
}
#endif
#endif
