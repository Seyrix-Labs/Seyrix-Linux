#define _GNU_SOURCE
#define _POSIX_C_SOURCE 200809L

#include "desktop/compositor/src/wm-config.h"

#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
	if (size > 65536) return 0;
	char *copy = malloc(size + 1);
	if (copy == NULL) return 0;
	memcpy(copy, data, size);
	copy[size] = '\0';
	FILE *stream = fmemopen(copy, size, "r");
	if (stream != NULL) {
		struct seyrix_wm_config config = {0};
		char error[256] = {0};
		(void)seyrix_wm_config_parse(stream, &config, error, sizeof(error));
		seyrix_wm_config_finish(&config);
		fclose(stream);
	}
	free(copy);
	return 0;
}
