#include "wm-config.h"

#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

static bool require(bool condition, const char *message) {
	if (!condition) fprintf(stderr, "FAIL: %s\n", message);
	return condition;
}

int main(void) {
	char root[] = "/tmp/seyrix-wm-config.XXXXXX";
	if (mkdtemp(root) == NULL) {
		perror("mkdtemp");
		return 1;
	}
	char config_home[512];
	char expected_path[512];
	char expected_file[512];
	char fallback_home[512];
	if (snprintf(config_home, sizeof(config_home), "%s/xdg", root) >=
			(int)sizeof(config_home) ||
		snprintf(expected_path, sizeof(expected_path), "%s/seyrix/window-management.conf",
			config_home) >= (int)sizeof(expected_path) ||
		snprintf(fallback_home, sizeof(fallback_home), "%s/home", root) >=
			(int)sizeof(fallback_home)) {
		fputs("FAIL: test path overflow\n", stderr);
		return 1;
	}
	if (snprintf(expected_file, sizeof(expected_file),
			"%s/.config/seyrix/window-management.conf", fallback_home) >=
			(int)sizeof(expected_file)) {
		fputs("FAIL: fallback path overflow\n", stderr);
		return 1;
	}
	if (mkdir(config_home, 0700) != 0 || mkdir(fallback_home, 0700) != 0 ||
			setenv("XDG_CONFIG_HOME", config_home, 1) != 0 ||
			setenv("HOME", fallback_home, 1) != 0) {
		perror("prepare config path fixtures");
		return 1;
	}

	char error[160];
	struct seyrix_wm_config config = {0};
	seyrix_wm_config_defaults(&config);
	bool ok = seyrix_wm_config_load(&config, error, sizeof(error));
	struct stat status;
	ok = require(ok && config.path != NULL && strcmp(config.path, expected_path) == 0,
		"XDG_CONFIG_HOME path discovery and missing-file defaults") && ok;
	ok = require(stat(expected_path, &status) != 0 && errno == ENOENT,
		"loading missing config does not create files") && ok;
	config.defaults.mode = SEYRIX_LAYOUT_TILING;
	config.defaults.outer_gap = 17;
	ok = require(seyrix_wm_config_set_app_class(&config, "org.example.Float",
		SEYRIX_WINDOW_FLOATING), "add config rule") && ok;
	ok = require(seyrix_wm_config_save(&config, error, sizeof(error)),
		"save creates parent directory and writes configuration") && ok;
	ok = require(stat(expected_path, &status) == 0 && S_ISREG(status.st_mode) &&
			(status.st_mode & 0777) == 0600, "saved file is regular and mode 0600") && ok;
	seyrix_wm_config_finish(&config);
	seyrix_wm_config_defaults(&config);
	ok = require(seyrix_wm_config_load(&config, error, sizeof(error)) &&
			config.defaults.mode == SEYRIX_LAYOUT_TILING &&
			config.defaults.outer_gap == 17,
		"reload saved file-backed settings") && ok;
	enum seyrix_window_classification classification = SEYRIX_WINDOW_TILED;
	ok = require(seyrix_wm_config_get_app_class(&config, "org.example.Float",
		&classification) && classification == SEYRIX_WINDOW_FLOATING,
		"reload saved app classification") && ok;
	seyrix_wm_config_finish(&config);

	ok = require(unsetenv("XDG_CONFIG_HOME") == 0,
		"select HOME fallback") && ok;
	seyrix_wm_config_defaults(&config);
	ok = require(seyrix_wm_config_load(&config, error, sizeof(error)) &&
			config.path != NULL && strcmp(config.path, expected_file) == 0,
		"HOME/.config fallback path discovery") && ok;
	seyrix_wm_config_finish(&config);

	if (unlink(expected_path) != 0 && errno != ENOENT) ok = false;
	char directory[1024];
	snprintf(directory, sizeof(directory), "%s/seyrix", config_home);
	(void)rmdir(directory);
	(void)rmdir(config_home);
	snprintf(directory, sizeof(directory), "%s/.config/seyrix", fallback_home);
	(void)rmdir(directory);
	snprintf(directory, sizeof(directory), "%s/.config", fallback_home);
	(void)rmdir(directory);
	(void)rmdir(fallback_home);
	(void)rmdir(root);
	if (!ok) return 1;
	puts("PASS: WM config path discovery, file loading, saving, and directory creation");
	return 0;
}
