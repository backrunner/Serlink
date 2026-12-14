#include "serlink_argon2.h"

#include <limits.h>
#include <stdlib.h>
#include <string.h>

#if defined(_WIN32)
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <process.h>
#include <windows.h>
#else
#include <pthread.h>
#if defined(__APPLE__)
#include <pthread/qos.h>
#endif
#endif

/* -------------------------------------------------------------------------- */
/* Helpers                                                                    */
/* -------------------------------------------------------------------------- */

static void serlink_secure_zero(void* ptr, size_t len) {
  if (ptr == NULL || len == 0) {
    return;
  }
  uintptr_t addr = (uintptr_t)ptr;
  if ((addr & 7U) == 0U && len >= 8U) {
    volatile uint64_t* p64 = (volatile uint64_t*)ptr;
    size_t words = len >> 3;
    while (words-- > 0) {
      *p64++ = 0;
    }
    ptr = (void*)p64;
    len &= 7U;
  }
  volatile uint8_t* p8 = (volatile uint8_t*)ptr;
  while (len-- > 0) {
    *p8++ = 0;
  }
}

static inline uint64_t rotr64(uint64_t w, unsigned c) {
  return (w >> c) | (w << (64U - c));
}

static inline uint64_t load64_le(const uint8_t* src) {
  return ((uint64_t)src[0]) | ((uint64_t)src[1] << 8) |
         ((uint64_t)src[2] << 16) | ((uint64_t)src[3] << 24) |
         ((uint64_t)src[4] << 32) | ((uint64_t)src[5] << 40) |
         ((uint64_t)src[6] << 48) | ((uint64_t)src[7] << 56);
}

static inline void store32_le(uint8_t* dst, uint32_t w) {
  dst[0] = (uint8_t)(w & 0xFFU);
  dst[1] = (uint8_t)((w >> 8) & 0xFFU);
  dst[2] = (uint8_t)((w >> 16) & 0xFFU);
  dst[3] = (uint8_t)((w >> 24) & 0xFFU);
}

static inline void store64_le(uint8_t* dst, uint64_t w) {
  dst[0] = (uint8_t)(w & 0xFFU);
  dst[1] = (uint8_t)((w >> 8) & 0xFFU);
  dst[2] = (uint8_t)((w >> 16) & 0xFFU);
  dst[3] = (uint8_t)((w >> 24) & 0xFFU);
  dst[4] = (uint8_t)((w >> 32) & 0xFFU);
  dst[5] = (uint8_t)((w >> 40) & 0xFFU);
  dst[6] = (uint8_t)((w >> 48) & 0xFFU);
  dst[7] = (uint8_t)((w >> 56) & 0xFFU);
}

/* -------------------------------------------------------------------------- */
/* RFC 7693 BLAKE2b (unkeyed, digest length 1..64)                            */
/* -------------------------------------------------------------------------- */

static const uint64_t kBlake2bIV[8] = {
    0x6a09e667f3bcc908ULL, 0xbb67ae8584caa73bULL, 0x3c6ef372fe94f82bULL,
    0xa54ff53a5f1d36f1ULL, 0x510e527fade682d1ULL, 0x9b05688c2b3e6c1fULL,
    0x1f83d9abfb41bd6bULL, 0x5be0cd19137e2179ULL,
};

static const uint8_t kBlake2bSigma[12][16] = {
    {0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15},
    {14, 10, 4, 8, 9, 15, 13, 6, 1, 12, 0, 2, 11, 7, 5, 3},
    {11, 8, 12, 0, 5, 2, 15, 13, 10, 14, 3, 6, 7, 1, 9, 4},
    {7, 9, 3, 1, 13, 12, 11, 14, 2, 6, 5, 10, 4, 0, 15, 8},
    {9, 0, 5, 7, 2, 4, 10, 15, 14, 1, 11, 12, 6, 8, 3, 13},
    {2, 12, 6, 10, 0, 11, 8, 3, 4, 13, 7, 5, 15, 14, 1, 9},
    {12, 5, 1, 15, 14, 13, 4, 10, 0, 7, 6, 3, 9, 2, 8, 11},
    {13, 11, 7, 14, 12, 1, 3, 9, 5, 0, 15, 4, 8, 6, 2, 10},
    {6, 15, 14, 9, 11, 3, 0, 8, 12, 2, 13, 7, 1, 4, 10, 5},
    {10, 2, 8, 4, 7, 6, 1, 5, 15, 11, 9, 14, 3, 12, 13, 0},
    {0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15},
    {14, 10, 4, 8, 9, 15, 13, 6, 1, 12, 0, 2, 11, 7, 5, 3},
};

typedef struct {
  uint64_t h[8];
  uint64_t t[2];
  uint8_t buf[128];
  size_t buflen;
  size_t outlen;
} Blake2bState;

#define BLAKE2B_G(r, i, a, b, c, d)                        \
  do {                                                     \
    a = a + b + m[kBlake2bSigma[r][2 * (i) + 0]];          \
    d = rotr64(d ^ a, 32);                                 \
    c = c + d;                                             \
    b = rotr64(b ^ c, 24);                                 \
    a = a + b + m[kBlake2bSigma[r][2 * (i) + 1]];          \
    d = rotr64(d ^ a, 16);                                 \
    c = c + d;                                             \
    b = rotr64(b ^ c, 63);                                 \
  } while (0)

#define BLAKE2B_ROUND(r)                                   \
  do {                                                     \
    BLAKE2B_G(r, 0, v[0], v[4], v[8], v[12]);              \
    BLAKE2B_G(r, 1, v[1], v[5], v[9], v[13]);              \
    BLAKE2B_G(r, 2, v[2], v[6], v[10], v[14]);             \
    BLAKE2B_G(r, 3, v[3], v[7], v[11], v[15]);             \
    BLAKE2B_G(r, 4, v[0], v[5], v[10], v[15]);             \
    BLAKE2B_G(r, 5, v[1], v[6], v[11], v[12]);             \
    BLAKE2B_G(r, 6, v[2], v[7], v[8], v[13]);              \
    BLAKE2B_G(r, 7, v[3], v[4], v[9], v[14]);              \
  } while (0)

static void blake2b_compress(Blake2bState* state,
                             const uint8_t block[128],
                             int is_last) {
  uint64_t m[16];
  uint64_t v[16];
  size_t i;

  for (i = 0; i < 16; ++i) {
    m[i] = load64_le(block + i * 8);
  }
  for (i = 0; i < 8; ++i) {
    v[i] = state->h[i];
    v[i + 8] = kBlake2bIV[i];
  }
  v[12] ^= state->t[0];
  v[13] ^= state->t[1];
  if (is_last) {
    v[14] = ~v[14];
  }

  BLAKE2B_ROUND(0);
  BLAKE2B_ROUND(1);
  BLAKE2B_ROUND(2);
  BLAKE2B_ROUND(3);
  BLAKE2B_ROUND(4);
  BLAKE2B_ROUND(5);
  BLAKE2B_ROUND(6);
  BLAKE2B_ROUND(7);
  BLAKE2B_ROUND(8);
  BLAKE2B_ROUND(9);
  BLAKE2B_ROUND(10);
  BLAKE2B_ROUND(11);

  for (i = 0; i < 8; ++i) {
    state->h[i] ^= v[i] ^ v[i + 8];
  }

  serlink_secure_zero(m, sizeof(m));
  serlink_secure_zero(v, sizeof(v));
}

static void blake2b_init(Blake2bState* state, size_t outlen) {
  size_t i;
  for (i = 0; i < 8; ++i) {
    state->h[i] = kBlake2bIV[i];
  }
  /* Unkeyed, fanout = 1, depth = 1, digest length = outlen. */
  state->h[0] ^= 0x01010000ULL ^ (uint64_t)outlen;
  state->t[0] = 0;
  state->t[1] = 0;
  state->buflen = 0;
  state->outlen = outlen;
}

static void blake2b_add_counter(Blake2bState* state, uint64_t inc) {
  state->t[0] += inc;
  if (state->t[0] < inc) {
    state->t[1] += 1;
  }
}

static void blake2b_update(Blake2bState* state,
                           const uint8_t* data,
                           size_t len) {
  if (len == 0) {
    return;
  }
  /* Keep up to 128 bytes buffered so the final block is always finalized with
     the last-block flag set in blake2b_final. */
  while (len > 0) {
    if (state->buflen == 128) {
      blake2b_add_counter(state, 128);
      blake2b_compress(state, state->buf, 0);
      state->buflen = 0;
    }
    if (state->buflen == 0 && len > 128) {
      blake2b_add_counter(state, 128);
      blake2b_compress(state, data, 0);
      data += 128;
      len -= 128;
    } else {
      size_t space = 128 - state->buflen;
      size_t take = (len < space) ? len : space;
      memcpy(state->buf + state->buflen, data, take);
      state->buflen += take;
      data += take;
      len -= take;
    }
  }
}

static void blake2b_final(Blake2bState* state, uint8_t* out) {
  uint8_t digest[64];
  size_t i;

  blake2b_add_counter(state, (uint64_t)state->buflen);
  if (state->buflen < 128) {
    memset(state->buf + state->buflen, 0, 128 - state->buflen);
  }
  blake2b_compress(state, state->buf, 1);

  for (i = 0; i < 8; ++i) {
    store64_le(digest + i * 8, state->h[i]);
  }
  memcpy(out, digest, state->outlen);

  serlink_secure_zero(digest, sizeof(digest));
  serlink_secure_zero(state, sizeof(*state));
}

static void blake2b_hash(uint8_t* out,
                         size_t outlen,
                         const uint8_t* in,
                         size_t inlen) {
  Blake2bState st;
  blake2b_init(&st, outlen);
  blake2b_update(&st, in, inlen);
  blake2b_final(&st, out);
}

/* RFC 9106 Section 3.3 variable-length hash H'^outlen(in). */
static void blake2b_long(uint8_t* out,
                         size_t outlen,
                         const uint8_t* in,
                         size_t inlen) {
  uint8_t outlen_le[4];
  Blake2bState st;

  store32_le(outlen_le, (uint32_t)outlen);
  if (outlen <= 64) {
    blake2b_init(&st, outlen);
    blake2b_update(&st, outlen_le, 4);
    blake2b_update(&st, in, inlen);
    blake2b_final(&st, out);
    return;
  }

  uint8_t v[64];
  blake2b_init(&st, 64);
  blake2b_update(&st, outlen_le, 4);
  blake2b_update(&st, in, inlen);
  blake2b_final(&st, v);

  memcpy(out, v, 32);
  uint8_t* dst = out + 32;
  size_t remaining = outlen - 32;

  while (remaining > 64) {
    blake2b_hash(v, 64, v, 64);
    memcpy(dst, v, 32);
    dst += 32;
    remaining -= 32;
  }

  blake2b_hash(dst, remaining, v, 64);
  serlink_secure_zero(v, sizeof(v));
}

/* -------------------------------------------------------------------------- */
/* RFC 9106 Argon2id Core                                                     */
/* -------------------------------------------------------------------------- */

#define ARGON2_QWORDS_IN_BLOCK 128U
#define ARGON2_BLOCK_SIZE 1024U
#define ARGON2_SYNC_POINTS 4U
#define ARGON2_ADDRESSES_IN_BLOCK 128U
#define ARGON2_VERSION 0x13U
#define ARGON2_TYPE_ID 2U
#define ARGON2_MAX_THREADS 64U

static inline uint64_t f_blamka(uint64_t x, uint64_t y) {
  const uint64_t m = 0xFFFFFFFFULL;
  return x + y + 2ULL * (x & m) * (y & m);
}

#define ARGON2_GB(a, b, c, d)     \
  do {                            \
    a = f_blamka(a, b);           \
    d = rotr64(d ^ a, 32);        \
    c = f_blamka(c, d);           \
    b = rotr64(b ^ c, 24);        \
    a = f_blamka(a, b);           \
    d = rotr64(d ^ a, 16);        \
    c = f_blamka(c, d);           \
    b = rotr64(b ^ c, 63);        \
  } while (0)

#define ARGON2_BLAKE2_ROUND_NOMSG(v0, v1, v2, v3, v4, v5, v6, v7, v8, v9, \
                                  v10, v11, v12, v13, v14, v15)            \
  do {                                                                     \
    ARGON2_GB(v0, v4, v8, v12);                                            \
    ARGON2_GB(v1, v5, v9, v13);                                            \
    ARGON2_GB(v2, v6, v10, v14);                                           \
    ARGON2_GB(v3, v7, v11, v15);                                           \
    ARGON2_GB(v0, v5, v10, v15);                                           \
    ARGON2_GB(v1, v6, v11, v12);                                           \
    ARGON2_GB(v2, v7, v8, v13);                                            \
    ARGON2_GB(v3, v4, v9, v14);                                            \
  } while (0)

static void fill_block(uint64_t* next_block,
                       const uint64_t* prev_block,
                       const uint64_t* ref_block,
                       int with_xor) {
  uint64_t block_r[ARGON2_QWORDS_IN_BLOCK];
  uint64_t block_tmp[ARGON2_QWORDS_IN_BLOCK];
  size_t i;

  for (i = 0; i < ARGON2_QWORDS_IN_BLOCK; ++i) {
    uint64_t r = prev_block[i] ^ ref_block[i];
    block_r[i] = r;
    block_tmp[i] = r;
  }

  /* Apply P row-wise (8 rows of 16 uint64_t). */
  for (i = 0; i < 8; ++i) {
    uint64_t* r = block_tmp + i * 16;
    ARGON2_BLAKE2_ROUND_NOMSG(r[0], r[1], r[2], r[3], r[4], r[5], r[6], r[7],
                              r[8], r[9], r[10], r[11], r[12], r[13], r[14],
                              r[15]);
  }

  /* Apply P column-wise (8 columns of 2 uint64_t stride 16). */
  for (i = 0; i < 8; ++i) {
    size_t c = i * 2;
    ARGON2_BLAKE2_ROUND_NOMSG(
        block_tmp[c], block_tmp[c + 1], block_tmp[16 + c], block_tmp[17 + c],
        block_tmp[32 + c], block_tmp[33 + c], block_tmp[48 + c],
        block_tmp[49 + c], block_tmp[64 + c], block_tmp[65 + c],
        block_tmp[80 + c], block_tmp[81 + c], block_tmp[96 + c],
        block_tmp[97 + c], block_tmp[112 + c], block_tmp[113 + c]);
  }

  if (with_xor) {
    for (i = 0; i < ARGON2_QWORDS_IN_BLOCK; ++i) {
      next_block[i] ^= block_tmp[i] ^ block_r[i];
    }
  } else {
    for (i = 0; i < ARGON2_QWORDS_IN_BLOCK; ++i) {
      next_block[i] = block_tmp[i] ^ block_r[i];
    }
  }
}

static void next_addresses(uint64_t address_block[ARGON2_QWORDS_IN_BLOCK],
                           uint64_t input_block[ARGON2_QWORDS_IN_BLOCK],
                           const uint64_t zero_block[ARGON2_QWORDS_IN_BLOCK]) {
  input_block[6] += 1;
  fill_block(address_block, zero_block, input_block, 0);
  fill_block(address_block, zero_block, address_block, 0);
}

static uint32_t index_alpha(uint32_t pass,
                            uint32_t slice,
                            uint32_t index,
                            uint32_t lane_length,
                            uint32_t segment_length,
                            uint32_t pseudo_rand,
                            int same_lane) {
  uint32_t reference_area_size;
  if (pass == 0) {
    if (slice == 0) {
      reference_area_size = index - 1U;
    } else if (same_lane) {
      reference_area_size = slice * segment_length + index - 1U;
    } else {
      reference_area_size =
          slice * segment_length + ((index == 0U) ? (uint32_t)-1 : 0U);
    }
  } else {
    if (same_lane) {
      reference_area_size = lane_length - segment_length + index - 1U;
    } else {
      reference_area_size = lane_length - segment_length +
                            ((index == 0U) ? (uint32_t)-1 : 0U);
    }
  }

  uint64_t relative_position = (uint64_t)pseudo_rand;
  relative_position = (relative_position * relative_position) >> 32;
  relative_position =
      (uint64_t)reference_area_size - 1ULL -
      (((uint64_t)reference_area_size * relative_position) >> 32);

  uint32_t start_position = 0;
  if (pass != 0) {
    start_position =
        (slice == ARGON2_SYNC_POINTS - 1U) ? 0U : (slice + 1U) * segment_length;
  }

  return (uint32_t)(((uint64_t)start_position + relative_position) %
                    (uint64_t)lane_length);
}

/* -------------------------------------------------------------------------- */
/* Portable Thread Barrier & Parallel Execution                               */
/* -------------------------------------------------------------------------- */

typedef struct {
#if defined(_WIN32)
  CRITICAL_SECTION lock;
  CONDITION_VARIABLE cond;
#else
  pthread_mutex_t lock;
  pthread_cond_t cond;
#endif
  uint32_t count;
  uint32_t waiting;
  uint32_t generation;
  int ready;
} SyncBarrier;

static int barrier_init(SyncBarrier* b) {
  b->count = 1;
  b->waiting = 0;
  b->generation = 0;
  b->ready = 0;
#if defined(_WIN32)
  InitializeCriticalSection(&b->lock);
  InitializeConditionVariable(&b->cond);
  return 0;
#else
  if (pthread_mutex_init(&b->lock, NULL) != 0) {
    return -1;
  }
  if (pthread_cond_init(&b->cond, NULL) != 0) {
    pthread_mutex_destroy(&b->lock);
    return -1;
  }
  return 0;
#endif
}

static void barrier_destroy(SyncBarrier* b) {
#if defined(_WIN32)
  DeleteCriticalSection(&b->lock);
#else
  pthread_cond_destroy(&b->cond);
  pthread_mutex_destroy(&b->lock);
#endif
}

static void barrier_start(SyncBarrier* b, uint32_t total_workers) {
#if defined(_WIN32)
  EnterCriticalSection(&b->lock);
  b->count = total_workers;
  b->ready = 1;
  WakeAllConditionVariable(&b->cond);
  LeaveCriticalSection(&b->lock);
#else
  pthread_mutex_lock(&b->lock);
  b->count = total_workers;
  b->ready = 1;
  pthread_cond_broadcast(&b->cond);
  pthread_mutex_unlock(&b->lock);
#endif
}

static void barrier_wait_start(SyncBarrier* b) {
#if defined(_WIN32)
  EnterCriticalSection(&b->lock);
  while (!b->ready) {
    SleepConditionVariableCS(&b->cond, &b->lock, INFINITE);
  }
  LeaveCriticalSection(&b->lock);
#else
  pthread_mutex_lock(&b->lock);
  while (!b->ready) {
    pthread_cond_wait(&b->cond, &b->lock);
  }
  pthread_mutex_unlock(&b->lock);
#endif
}

static void barrier_wait(SyncBarrier* b) {
#if defined(_WIN32)
  EnterCriticalSection(&b->lock);
  uint32_t gen = b->generation;
  b->waiting += 1;
  if (b->waiting == b->count) {
    b->waiting = 0;
    b->generation += 1;
    WakeAllConditionVariable(&b->cond);
  } else {
    while (gen == b->generation) {
      SleepConditionVariableCS(&b->cond, &b->lock, INFINITE);
    }
  }
  LeaveCriticalSection(&b->lock);
#else
  pthread_mutex_lock(&b->lock);
  uint32_t gen = b->generation;
  b->waiting += 1;
  if (b->waiting == b->count) {
    b->waiting = 0;
    b->generation += 1;
    pthread_cond_broadcast(&b->cond);
  } else {
    while (gen == b->generation) {
      pthread_cond_wait(&b->cond, &b->lock);
    }
  }
  pthread_mutex_unlock(&b->lock);
#endif
}

typedef struct {
  uint64_t* memory;
  uint32_t memory_blocks;
  uint32_t lane_length;
  uint32_t segment_length;
  uint32_t lanes;
  uint32_t passes;
  uint32_t total_workers;
  SyncBarrier barrier;
} Argon2Context;

static void fill_segment(const Argon2Context* ctx,
                         uint32_t pass,
                         uint32_t slice,
                         uint32_t lane) {
  uint64_t address_block[ARGON2_QWORDS_IN_BLOCK];
  uint64_t input_block[ARGON2_QWORDS_IN_BLOCK];
  uint64_t zero_block[ARGON2_QWORDS_IN_BLOCK];

  const int data_independent = (pass == 0 && slice < 2);
  if (data_independent) {
    memset(zero_block, 0, sizeof(zero_block));
    memset(input_block, 0, sizeof(input_block));
    input_block[0] = pass;
    input_block[1] = lane;
    input_block[2] = slice;
    input_block[3] = ctx->memory_blocks;
    input_block[4] = ctx->passes;
    input_block[5] = ARGON2_TYPE_ID;
    if (pass == 0 && slice == 0) {
      next_addresses(address_block, input_block, zero_block);
    }
  }

  uint32_t starting_index = (pass == 0 && slice == 0) ? 2U : 0U;
  uint32_t curr_offset =
      lane * ctx->lane_length + slice * ctx->segment_length + starting_index;
  uint32_t prev_offset = (curr_offset % ctx->lane_length == 0U)
                             ? (curr_offset + ctx->lane_length - 1U)
                             : (curr_offset - 1U);

  const int with_xor = (pass > 0);
  for (uint32_t i = starting_index; i < ctx->segment_length;
       ++i, ++curr_offset, ++prev_offset) {
    if (curr_offset % ctx->lane_length == 1U) {
      prev_offset = curr_offset - 1U;
    }

    uint64_t pseudo_rand;
    if (data_independent) {
      if (i % ARGON2_ADDRESSES_IN_BLOCK == 0U) {
        next_addresses(address_block, input_block, zero_block);
      }
      pseudo_rand = address_block[i % ARGON2_ADDRESSES_IN_BLOCK];
    } else {
      pseudo_rand = ctx->memory[(size_t)prev_offset * ARGON2_QWORDS_IN_BLOCK];
    }

    uint32_t ref_lane = (uint32_t)((pseudo_rand >> 32) % (uint64_t)ctx->lanes);
    if (pass == 0 && slice == 0) {
      ref_lane = lane;
    }

    uint32_t ref_index = index_alpha(
        pass, slice, i, ctx->lane_length, ctx->segment_length,
        (uint32_t)(pseudo_rand & 0xFFFFFFFFULL), ref_lane == lane);
    size_t ref_offset =
        (size_t)ref_lane * (size_t)ctx->lane_length + (size_t)ref_index;

    fill_block(ctx->memory + (size_t)curr_offset * ARGON2_QWORDS_IN_BLOCK,
               ctx->memory + (size_t)prev_offset * ARGON2_QWORDS_IN_BLOCK,
               ctx->memory + ref_offset * ARGON2_QWORDS_IN_BLOCK, with_xor);
  }

  if (data_independent) {
    serlink_secure_zero(address_block, sizeof(address_block));
    serlink_secure_zero(input_block, sizeof(input_block));
  }
}

typedef struct {
  Argon2Context* ctx;
  uint32_t worker_id;
} WorkerArg;

static void run_worker_loop(Argon2Context* ctx, uint32_t worker_id) {
  for (uint32_t pass = 0; pass < ctx->passes; ++pass) {
    for (uint32_t slice = 0; slice < ARGON2_SYNC_POINTS; ++slice) {
      for (uint32_t lane = worker_id; lane < ctx->lanes;
           lane += ctx->total_workers) {
        fill_segment(ctx, pass, slice, lane);
      }
      if (ctx->total_workers > 1U) {
        barrier_wait(&ctx->barrier);
      }
    }
  }
}

#if defined(_WIN32)
static unsigned __stdcall worker_thread_entry(void* raw) {
  WorkerArg* arg = (WorkerArg*)raw;
  barrier_wait_start(&arg->ctx->barrier);
  run_worker_loop(arg->ctx, arg->worker_id);
  return 0;
}
#else
static void* worker_thread_entry(void* raw) {
  WorkerArg* arg = (WorkerArg*)raw;
  barrier_wait_start(&arg->ctx->barrier);
  run_worker_loop(arg->ctx, arg->worker_id);
  return NULL;
}
#endif

static void fill_memory_blocks(Argon2Context* ctx) {
  uint32_t max_threads =
      (ctx->lanes < ARGON2_MAX_THREADS) ? ctx->lanes : ARGON2_MAX_THREADS;

  if (max_threads <= 1U || barrier_init(&ctx->barrier) != 0) {
    ctx->total_workers = 1U;
    run_worker_loop(ctx, 0U);
    return;
  }

  WorkerArg args[ARGON2_MAX_THREADS];
#if defined(_WIN32)
  HANDLE threads[ARGON2_MAX_THREADS];
#else
  pthread_t threads[ARGON2_MAX_THREADS];
#if defined(__APPLE__)
  pthread_attr_t thread_attr;
  int has_thread_attr = (pthread_attr_init(&thread_attr) == 0);
  if (has_thread_attr) {
    (void)pthread_attr_set_qos_class_np(&thread_attr, QOS_CLASS_USER_INITIATED,
                                        0);
  }
#endif
#endif
  uint32_t spawned = 0U;

  for (uint32_t i = 1U; i < max_threads; ++i) {
    args[spawned].ctx = ctx;
    args[spawned].worker_id = spawned + 1U;
#if defined(_WIN32)
    uintptr_t handle = _beginthreadex(NULL, 0, worker_thread_entry,
                                      &args[spawned], 0, NULL);
    if (handle == 0) {
      break;
    }
    threads[spawned] = (HANDLE)handle;
#else
    const pthread_attr_t* attr_ptr = NULL;
#if defined(__APPLE__)
    if (has_thread_attr) {
      attr_ptr = &thread_attr;
    }
#endif
    if (pthread_create(&threads[spawned], attr_ptr, worker_thread_entry,
                       &args[spawned]) != 0) {
      break;
    }
#endif
    spawned += 1U;
  }
#if defined(__APPLE__)
  if (has_thread_attr) {
    pthread_attr_destroy(&thread_attr);
  }
#endif

  ctx->total_workers = 1U + spawned;
  barrier_start(&ctx->barrier, ctx->total_workers);

  /* Main thread executes worker 0 in parallel with spawned helper threads. */
  run_worker_loop(ctx, 0U);

  for (uint32_t i = 0U; i < spawned; ++i) {
#if defined(_WIN32)
    WaitForSingleObject(threads[i], INFINITE);
    CloseHandle(threads[i]);
#else
    pthread_join(threads[i], NULL);
#endif
  }

  barrier_destroy(&ctx->barrier);
}

/* -------------------------------------------------------------------------- */
/* Public Entry Point                                                         */
/* -------------------------------------------------------------------------- */

SERLINK_ARGON2_EXPORT int32_t serlink_argon2id_hash(
    const uint8_t* password,
    size_t password_len,
    const uint8_t* salt,
    size_t salt_len,
    uint32_t iterations,
    uint32_t memory_kib,
    uint32_t parallelism,
    uint8_t* out_hash,
    size_t out_hash_len) {
  if ((password == NULL && password_len > 0) ||
      (salt == NULL && salt_len > 0) || out_hash == NULL) {
    return SERLINK_ARGON2_ERR_INVALID_ARG;
  }
  if (iterations < 1U || parallelism < 1U || out_hash_len < 4U ||
      out_hash_len > UINT32_MAX || password_len > UINT32_MAX ||
      salt_len > UINT32_MAX) {
    return SERLINK_ARGON2_ERR_INVALID_ARG;
  }
  if ((uint64_t)memory_kib < 8ULL * (uint64_t)parallelism) {
    return SERLINK_ARGON2_ERR_INVALID_ARG;
  }

  uint32_t segment_length = memory_kib / (ARGON2_SYNC_POINTS * parallelism);
  if (segment_length < 2U) {
    return SERLINK_ARGON2_ERR_INVALID_ARG;
  }
  uint32_t lane_length = segment_length * ARGON2_SYNC_POINTS;
  uint32_t memory_blocks = lane_length * parallelism;

  size_t total_bytes = (size_t)memory_blocks * (size_t)ARGON2_BLOCK_SIZE;
  if (total_bytes / (size_t)ARGON2_BLOCK_SIZE != (size_t)memory_blocks) {
    return SERLINK_ARGON2_ERR_OOM;
  }

  uint64_t* memory = (uint64_t*)malloc(total_bytes);
  if (memory == NULL) {
    return SERLINK_ARGON2_ERR_OOM;
  }

  /* Compute initial 64-byte H0 digest (RFC 9106 Section 3.2). */
  uint8_t h0[64];
  uint8_t le[4];
  Blake2bState st;
  blake2b_init(&st, 64);
  store32_le(le, parallelism);
  blake2b_update(&st, le, 4);
  store32_le(le, (uint32_t)out_hash_len);
  blake2b_update(&st, le, 4);
  store32_le(le, memory_kib);
  blake2b_update(&st, le, 4);
  store32_le(le, iterations);
  blake2b_update(&st, le, 4);
  store32_le(le, ARGON2_VERSION);
  blake2b_update(&st, le, 4);
  store32_le(le, ARGON2_TYPE_ID);
  blake2b_update(&st, le, 4);
  store32_le(le, (uint32_t)password_len);
  blake2b_update(&st, le, 4);
  if (password_len > 0) {
    blake2b_update(&st, password, password_len);
  }
  store32_le(le, (uint32_t)salt_len);
  blake2b_update(&st, le, 4);
  if (salt_len > 0) {
    blake2b_update(&st, salt, salt_len);
  }
  /* Empty optional secret and empty associated data. */
  store32_le(le, 0U);
  blake2b_update(&st, le, 4);
  blake2b_update(&st, le, 4);
  blake2b_final(&st, h0);

  /* Initialize B[lane][0] and B[lane][1] for every lane. */
  uint8_t init_input[72];
  uint8_t block_bytes[ARGON2_BLOCK_SIZE];
  memcpy(init_input, h0, 64);
  for (uint32_t lane = 0U; lane < parallelism; ++lane) {
    store32_le(init_input + 68, lane);

    store32_le(init_input + 64, 0U);
    blake2b_long(block_bytes, ARGON2_BLOCK_SIZE, init_input, 72);
    uint64_t* b0 = memory + (size_t)lane * (size_t)lane_length *
                                ARGON2_QWORDS_IN_BLOCK;
    for (size_t j = 0; j < ARGON2_QWORDS_IN_BLOCK; ++j) {
      b0[j] = load64_le(block_bytes + j * 8);
    }

    store32_le(init_input + 64, 1U);
    blake2b_long(block_bytes, ARGON2_BLOCK_SIZE, init_input, 72);
    uint64_t* b1 = b0 + ARGON2_QWORDS_IN_BLOCK;
    for (size_t j = 0; j < ARGON2_QWORDS_IN_BLOCK; ++j) {
      b1[j] = load64_le(block_bytes + j * 8);
    }
  }
  serlink_secure_zero(h0, sizeof(h0));
  serlink_secure_zero(init_input, sizeof(init_input));

  /* Run iterations across all lanes. Elevate to USER_INITIATED on Apple
     platforms so iOS/macOS schedule interactive vault unlock on P-cores rather
     than background Efficiency cores, then restore original QoS. */
#if defined(__APPLE__)
  qos_class_t orig_qos = QOS_CLASS_UNSPECIFIED;
  int orig_rel_priority = 0;
  int restore_qos =
      (pthread_get_qos_class_np(pthread_self(), &orig_qos, &orig_rel_priority) ==
       0);
  (void)pthread_set_qos_class_self_np(QOS_CLASS_USER_INITIATED, 0);
#endif
  Argon2Context ctx;
  ctx.memory = memory;
  ctx.memory_blocks = memory_blocks;
  ctx.lane_length = lane_length;
  ctx.segment_length = segment_length;
  ctx.lanes = parallelism;
  ctx.passes = iterations;
  ctx.total_workers = 1U;
  fill_memory_blocks(&ctx);
#if defined(__APPLE__)
  if (restore_qos) {
    (void)pthread_set_qos_class_self_np(orig_qos, orig_rel_priority);
  }
#endif

  /* Finalize: XOR the last block of every lane, then apply H'^out_hash_len. */
  uint64_t final_block[ARGON2_QWORDS_IN_BLOCK];
  memcpy(final_block,
         memory + (size_t)(lane_length - 1U) * ARGON2_QWORDS_IN_BLOCK,
         ARGON2_BLOCK_SIZE);
  for (uint32_t lane = 1U; lane < parallelism; ++lane) {
    const uint64_t* lane_last =
        memory + ((size_t)lane * (size_t)lane_length +
                  (size_t)(lane_length - 1U)) *
                     ARGON2_QWORDS_IN_BLOCK;
    for (size_t j = 0; j < ARGON2_QWORDS_IN_BLOCK; ++j) {
      final_block[j] ^= lane_last[j];
    }
  }
  for (size_t j = 0; j < ARGON2_QWORDS_IN_BLOCK; ++j) {
    store64_le(block_bytes + j * 8, final_block[j]);
  }
  blake2b_long(out_hash, out_hash_len, block_bytes, ARGON2_BLOCK_SIZE);

  serlink_secure_zero(final_block, sizeof(final_block));
  serlink_secure_zero(block_bytes, sizeof(block_bytes));
  serlink_secure_zero(memory, total_bytes);
  free(memory);
  return SERLINK_ARGON2_OK;
}
