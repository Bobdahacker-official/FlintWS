#pragma once
#include <stdbool.h>
#include <stdint.h>

#define A_BASE 0x08020000u
#define B_BASE 0x08120000u
#define SLOT_BYTES 0x20000u
#define MAX_APP (SLOT_BYTES-96u)
#define MAGIC 0x464d3151u
#define ATTEMPT 0x74726961u
#define ACCEPT 0x6f6b6179u
typedef struct {
    uint32_t magic, base, size, crc, generation, inverse, reserved[2];
    uint32_t attempted[8], confirmed[8];
} Record;
_Static_assert(sizeof(Record)==96,"one record spans three H7 flash words");
static inline const Record *record(uintptr_t base) { return (const Record *)(base+MAX_APP); }
uint32_t crc32(const void *,uint32_t);
bool valid(uint32_t base);
bool erase_slot(uint32_t base);
bool program_word(uint32_t address,const uint32_t data[8]);
bool mark(uint32_t base,bool confirmed);
static inline bool eligible(const Record *r) {
    return r->confirmed[0]==ACCEPT || r->attempted[0]==UINT32_MAX;
}
static inline uint32_t select_slot(const Record *a,bool va,const Record *b,bool vb) {
    bool x=va && eligible(a), y=vb && eligible(b);
    if (y && (!x || b->generation>a->generation)) return B_BASE;
    return x ? A_BASE : 0;
}
