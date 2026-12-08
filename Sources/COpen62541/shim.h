#if defined(__linux__)
/* open62541/config.h forces _XOPEN_SOURCE/_GNU_SOURCE, which changes glibc's `fd_set` layout (fds_bits vs
 * __fds_bits). Swift's own Glibc module defines it the default way, and Clang then rejects the two definitions
 * as conflicting. Including these first fixes the layout before open62541's feature macros can change it. */
#include <sys/types.h>
#include <sys/select.h>
#include <sys/socket.h>
#endif

#include <open62541/client.h>
#include <open62541/client_config_default.h>
#include <open62541/client_highlevel.h>
#include <open62541/server.h>
#include <open62541/server_config_default.h>

/// Swift imports the C array `UA_TYPES` as a tuple, so taking its address there would
/// point at a copy. This returns the real, stable address of element `i`.
static inline const UA_DataType *nz_ua_type(int i) { return &UA_TYPES[i]; }
