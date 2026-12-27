#include <stdint.h>
uint64_t scanner_id(void);
int scanner_info(uint64_t id, char *name, int capacity);
int scanner_open(uint64_t id);
void scanner_close(void);
int scanner_send(const void *data, uint32_t size);
int scanner_read(void *data, uint32_t *size);
