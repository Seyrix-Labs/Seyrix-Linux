#include "../desktop/session-supervisor/path-policy.h"

#include <stdio.h>
#include <string.h>

int main(void) {
	char path[64];
	if (!seyrix_supervisor_runtime_path_fits("/run/user/1000", sizeof(path)) ||
			seyrix_supervisor_runtime_path_fits("run/user/1000", sizeof(path)) ||
			seyrix_supervisor_runtime_path_fits("/too/long", 4)) {
		fputs("FAIL: runtime path bounds\n", stderr);
		return 1;
	}
	if (!seyrix_supervisor_path_join(path, sizeof(path), "/run/user/1000",
			"seyrix/settings-v1.sock") ||
			strcmp(path, "/run/user/1000/seyrix/settings-v1.sock") != 0) {
		fputs("FAIL: valid nested socket path\n", stderr);
		return 1;
	}
	if (seyrix_supervisor_path_join(path, sizeof(path), "relative", "file") ||
			seyrix_supervisor_path_join(path, sizeof(path), "/run/user/1000", "../escape") ||
			seyrix_supervisor_path_join(path, sizeof(path), "/run/user/1000", "seyrix//sock") ||
			seyrix_supervisor_path_join(path, sizeof(path), "/run/user/1000", "/absolute")) {
		fputs("FAIL: invalid path was accepted\n", stderr);
		return 1;
	}
	char short_path[8];
	if (seyrix_supervisor_path_join(short_path, sizeof(short_path), "/run", "file") ||
		memchr(short_path, '\0', sizeof(short_path)) == NULL) {
		fputs("FAIL: truncated path handling\n", stderr);
		return 1;
	}
	puts("PASS: supervisor runtime and relative path policy");
	return 0;
}
