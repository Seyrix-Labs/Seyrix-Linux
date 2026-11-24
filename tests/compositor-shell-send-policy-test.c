#include "socket-send.h"

#include <stdio.h>

int main(void) {
	if (!seyrix_socket_send_would_block(-1, EAGAIN) ||
			!seyrix_socket_send_would_block(-1, EWOULDBLOCK) ||
			seyrix_socket_send_would_block(2, EAGAIN) ||
			seyrix_socket_send_would_block(1, EWOULDBLOCK) ||
			seyrix_socket_send_would_block(-1, EPIPE)) {
		fputs("FAIL: only a negative send with EAGAIN is retryable\n", stderr);
		return 1;
	}
	puts("PASS: short sends cannot inherit stale EAGAIN state");
	return 0;
}
