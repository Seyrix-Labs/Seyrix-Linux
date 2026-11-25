#include "desktop/common/shell-ipc.h"
#include "desktop/shell/src/shell-state.h"

#include <stddef.h>
#include <stdint.h>

int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
	struct seyrix_shell_request request;
	(void)seyrix_shell_ipc_decode_request(data, size,
		(uint8_t)SEYRIX_SHELL_WORKSPACE_COUNT, &request);
	return 0;
}
