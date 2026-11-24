#include <stdio.h>

#include "popup.h"

int main(void) {
	struct seyrix_server server = {0};
	seyrix_popup_finish(&server);
	puts("popup cleanup accepts an uninitialized server list");
	return 0;
}
