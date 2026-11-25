#include "desktop/common/settings-ipc.h"
#include "desktop/settings/src/settings-model.h"

#include <stddef.h>
#include <stdint.h>

int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
	struct seyrix_settings_frame frame;
	if (seyrix_settings_decode_frame(data, size, &frame)) {
		struct seyrix_settings_snapshot snapshot;
		(void)seyrix_settings_snapshot_parse(frame.payload, frame.payload_size,
			frame.revision, &snapshot);
	}
	if (size <= SEYRIX_SETTINGS_MAX_PACKET_SIZE) {
		struct seyrix_settings_snapshot snapshot;
		(void)seyrix_settings_snapshot_parse(data, size, 0, &snapshot);
	}
	return 0;
}
