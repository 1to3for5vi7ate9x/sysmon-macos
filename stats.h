#ifndef STATS_H
#define STATS_H

#include <stdint.h>

// CPU statistics
typedef struct {
    double usage_percent;
} cpu_stats_t;

// Memory statistics
typedef struct {
    uint64_t used_bytes;
    uint64_t total_bytes;
    double used_gb;
    double total_gb;
} mem_stats_t;

// Disk statistics
typedef struct {
    uint64_t used_bytes;
    uint64_t total_bytes;
    uint64_t free_bytes;
    double used_gb;
    double free_gb;
} disk_stats_t;

// Network statistics
typedef struct {
    uint64_t bytes_in;
    uint64_t bytes_out;
    double rate_in_mbps;   // MB/s
    double rate_out_mbps;  // MB/s
} net_stats_t;

// Initialize the stats module (call once at startup)
int stats_init(void);

// Cleanup (call before exit)
void stats_cleanup(void);

// Get current statistics
int get_cpu_stats(cpu_stats_t *stats);
int get_mem_stats(mem_stats_t *stats);
int get_disk_stats(disk_stats_t *stats);
int get_net_stats(net_stats_t *stats);

#endif // STATS_H
