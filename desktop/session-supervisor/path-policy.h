#ifndef SEYRIX_SUPERVISOR_PATH_POLICY_H
#define SEYRIX_SUPERVISOR_PATH_POLICY_H

#include <stdbool.h>
#include <stddef.h>
#include <stdio.h>
#include <string.h>

static inline bool seyrix_supervisor_runtime_path_fits(const char *path,
		size_t capacity) {
	return path != NULL && capacity > 0 && path[0] == '/' &&
		memchr(path, '\0', capacity) != NULL;
}

static inline bool seyrix_supervisor_relative_path_valid(const char *path) {
	if (path == NULL || path[0] == '\0' || path[0] == '/') return false;
	const char *component = path;
	for (const unsigned char *cursor = (const unsigned char *)path;; cursor++) {
		if (*cursor == '/' || *cursor == '\0') {
			size_t length = (size_t)((const char *)cursor - component);
			if (length == 0 || (length == 1 && component[0] == '.') ||
					(length == 2 && component[0] == '.' && component[1] == '.')) {
				return false;
			}
			if (*cursor == '\0') break;
			component = (const char *)cursor + 1;
		} else if (*cursor < 0x20 || *cursor == 0x7f) {
			return false;
		}
	}
	return true;
}

static inline bool seyrix_supervisor_path_join(char *destination,
		size_t capacity, const char *directory, const char *name) {
	if (destination == NULL || capacity == 0 || directory == NULL ||
			directory[0] != '/' || !seyrix_supervisor_relative_path_valid(name)) {
		return false;
	}
	int length = snprintf(destination, capacity, "%s/%s", directory, name);
	return length > 0 && (size_t)length < capacity;
}

#endif
