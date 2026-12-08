#include <open62541/client.h>
#include <open62541/client_config_default.h>
#include <open62541/client_highlevel.h>
#include <open62541/server.h>
#include <open62541/server_config_default.h>

/// Swift imports the C array `UA_TYPES` as a tuple, so taking its address there would
/// point at a copy. This returns the real, stable address of element `i`.
static inline const UA_DataType *nz_ua_type(int i) { return &UA_TYPES[i]; }
