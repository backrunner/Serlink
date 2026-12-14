#ifndef SERLINK_ARGON2_H
#define SERLINK_ARGON2_H

#include <stddef.h>
#include <stdint.h>

#if defined(_WIN32)
#define SERLINK_ARGON2_EXPORT __declspec(dllexport)
#elif defined(__GNUC__) || defined(__clang__)
#define SERLINK_ARGON2_EXPORT \
  __attribute__((visibility("default"))) __attribute__((used))
#else
#define SERLINK_ARGON2_EXPORT
#endif

#ifdef __cplusplus
extern "C" {
#endif

/* Return codes for serlink_argon2id_hash. */
#define SERLINK_ARGON2_OK 0
#define SERLINK_ARGON2_ERR_INVALID_ARG -1
#define SERLINK_ARGON2_ERR_OOM -2

/**
 * Computes RFC 9106 Argon2id (version 0x13 = 19) with empty optional secret
 * and empty associated data.
 *
 * Returns SERLINK_ARGON2_OK (0) on success, or a negative error code on
 * failure. Sensitive working buffers are scrubbed before returning.
 */
SERLINK_ARGON2_EXPORT int32_t serlink_argon2id_hash(
    const uint8_t* password,
    size_t password_len,
    const uint8_t* salt,
    size_t salt_len,
    uint32_t iterations,
    uint32_t memory_kib,
    uint32_t parallelism,
    uint8_t* out_hash,
    size_t out_hash_len);

#ifdef __cplusplus
}
#endif

#endif /* SERLINK_ARGON2_H */
