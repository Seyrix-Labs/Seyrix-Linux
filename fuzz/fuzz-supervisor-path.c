#include "desktop/session-supervisor/path-policy.h"

#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
	if (size > 8192) return 0;
	size_t split = size == 0 ? 0 : (size_t)data[0] % (size + 1);
	char *directory = malloc(split + 1);
	char *name = malloc(size - split + 1);
	if (directory == NULL || name == NULL) {
		free(directory);
		free(name);
		return 0;
	}
	memcpy(directory, data, split);
	directory[split] = '\0';
	memcpy(name, data + split, size - split);
	name[size - split] = '\0';
	char output[4096];
	if (seyrix_supervisor_path_join(output, sizeof(output), directory, name)) {
		if (memchr(output, '\0', sizeof(output)) == NULL || output[0] != '/') abort();
	}
	free(directory);
	free(name);
	return 0;
}
