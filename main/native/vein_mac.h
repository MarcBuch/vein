/* Native macOS bridge for Vein (clipboard, frontmost app, app launching, Finder, appearance, bundled
 * files, App Nap, caffeinate, sealed files).
 *
 * Conventions: every byte buffer is (pointer, length) with explicit lengths, never NUL
 * terminated, and may contain NUL bytes. Output buffers are owned by the caller and are never
 * written beyond their capacity. Results are never truncated: if the data does not fit, the call
 * reports it instead. Nothing here returns memory the caller must free.
 *
 * Pasteboard name: length 0 means the general pasteboard; otherwise the named pasteboard
 * (used by tests). Names starting with "Apple CFPasteboard" (system boards) are refused.
 *
 * Key override: key_len 0 means the master key from the login keychain; key_len 32 uses that key
 * and never touches the keychain; any other length fails.
 */
#ifndef VEIN_MAC_H
#define VEIN_MAC_H

#include <stdint.h>

#define VEIN_OK 0
#define VEIN_NONE 1 /* nothing to return: skipped, empty, absent or too big for the buffer */
#define VEIN_ERR (-1)

#define VEIN_CLIP_MAX_BYTES ((uint64_t)100000u)
#define VEIN_KEY_BYTES ((uint64_t)32u)
#define VEIN_SEAL_MAX_BYTES ((uint64_t)67108864u)

/* Pasteboard changeCount, or -1 for a refused board name. */
int64_t blood_vein_clip_change(const uint8_t *board, uint64_t board_len);

/* Plain text, as UTF-8 into out[0..out_cap], its length in *out_len. Types are checked first:
 * concealed, transient, auto-generated, 1Password and file-URL boards give VEIN_NONE without
 * reading any contents. VEIN_NONE as well for no text, empty text, over VEIN_CLIP_MAX_BYTES
 * or over out_cap. */
int32_t blood_vein_clip_read(const uint8_t *board, uint64_t board_len,
                             uint8_t *out, uint64_t out_cap, uint64_t *out_len);

/* Replaces the board with the UTF-8 text; returns the new changeCount, or -1. */
int64_t blood_vein_clip_write(const uint8_t *board, uint64_t board_len,
                              const uint8_t *text, uint64_t text_len);

/* Tests only, named boards only (board_len > 0): like clip_write, plus a second item type
 * carrying `data` (e.g. org.nspasteboard.ConcealedType or public.file-url). */
int64_t blood_vein_clip_write_marked(const uint8_t *board, uint64_t board_len,
                                     const uint8_t *text, uint64_t text_len,
                                     const uint8_t *type, uint64_t type_len,
                                     const uint8_t *data, uint64_t data_len);

/* Tests only, named boards only: releases the board globally. */
int32_t blood_vein_clip_release(const uint8_t *board, uint64_t board_len);

/* Name of the frontmost app: its bundle's file name without ".app", as Vein lists apps, or the
 * localized name if it has no such bundle. *out_len is always the full length; the bytes are
 * copied only if they fit in out_cap. VEIN_NONE when there is no frontmost app. */
int32_t blood_vein_front_app(uint8_t *out, uint64_t out_cap, uint64_t *out_len);

/* Tests only: the name blood_vein_front_app gives for an app whose bundle is at path (empty for
 * none) and whose localized name is `shown`. */
int32_t blood_vein_listed_name(const uint8_t *path, uint64_t path_len, const uint8_t *shown, uint64_t shown_len,
                               uint8_t *out, uint64_t out_cap, uint64_t *out_len);

/* Starts opening the app bundle at path (activates it) and returns at once. VEIN_OK means the
 * request was queued; a failure while launching is printed to stderr from the completion
 * handler. VEIN_ERR for an unusable path. */
int32_t blood_vein_open_app(const uint8_t *path, uint64_t path_len);

/* Asks Finder to show the folder holding path with that item selected, and brings Finder to the
 * front. VEIN_OK means Finder was asked. VEIN_ERR, and nothing opens, for a path that is not
 * absolute or does not exist. */
int32_t blood_vein_reveal(const uint8_t *path, uint64_t path_len);

/* 1 if macOS is in dark mode now ("Auto" included), else 0. */
int32_t blood_vein_dark_mode(void);

/* 1 if Reduce Motion is on in the Accessibility settings, else 0. */
int32_t blood_vein_reduce_motion(void);

/* Full path of the file `name` (no folders) in the app bundle's Resources. VEIN_NONE when it is
 * not there, as for a binary run outside its bundle. */
int32_t blood_vein_resource(const uint8_t *name, uint64_t name_len,
                            uint8_t *out, uint64_t out_cap, uint64_t *out_len);

/* Opts out of App Nap for the rest of the process lifetime; idempotent. */
void blood_vein_stay_ready(void);

/* Keeps the Mac awake with /usr/bin/caffeinate -di -w <Vein's pid>: the display and the system stay
 * awake, and caffeinate ends by itself when Vein does, even if Vein crashes. No shell; its standard
 * streams are the null device. Only one is ever held. start: VEIN_OK if it runs after the call
 * (also if it already did, without a second one); VEIN_ERR if it could not launch. stop: signals
 * it and returns; running is 0 at once, and the system reaps it a moment later; VEIN_OK also when
 * none ran. running: 1 if the process is alive, 0 if not started, stopped or killed from outside.
 * While it runs and the app exists, Vein's drop with an open eye in the menu bar offers "Let the
 * Mac sleep" (stop); it goes when caffeinate ends, however it ends. Without an app (tests) there
 * is no icon. */
int32_t blood_vein_caffeinate_start(void);
int32_t blood_vein_caffeinate_stop(void);
int32_t blood_vein_caffeinate_running(void);

/* Output size of seal: 1 version byte + 16 IV + padded ciphertext + 32 MAC. unseal needs at most
 * in_len bytes. Both return VEIN_OK with *out_len set, or VEIN_ERR; no plaintext fallback. */
int32_t blood_vein_seal(const uint8_t *key, uint64_t key_len,
                        const uint8_t *in, uint64_t in_len,
                        uint8_t *out, uint64_t out_cap, uint64_t *out_len);
int32_t blood_vein_unseal(const uint8_t *key, uint64_t key_len,
                          const uint8_t *in, uint64_t in_len,
                          uint8_t *out, uint64_t out_cap, uint64_t *out_len);

#endif
