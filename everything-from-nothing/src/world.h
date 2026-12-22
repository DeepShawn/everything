// world.h -- header of build/world.bin (offsets in units of the element they point to)
#pragma once
#include <stdint.h>
struct WH { int magic,n; struct { int W,H,nl; float a0,b0,da; int64_t S[10],C[10],N[10]; } m[2]; };
