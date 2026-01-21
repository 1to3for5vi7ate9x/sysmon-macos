#include "stats.h"
#include <mach/mach.h>
#include <mach/mach_host.h>
#include <sys/sysctl.h>
#include <sys/mount.h>
#include <net/if.h>
#include <ifaddrs.h>
#include <string.h>
#include <time.h>

// Internal state for CPU calculation (need previous values)
static uint64_t prev_total_ticks = 0;
static uint64_t prev_idle_ticks = 0;

// Internal state for network rate calculation
static uint64_t prev_bytes_in = 0;
static uint64_t prev_bytes_out = 0;
static time_t prev_net_time = 0;

int stats_init(void) {
    // Initialize CPU baseline
    cpu_stats_t cpu;
    get_cpu_stats(&cpu);

    // Initialize network baseline
    net_stats_t net;
    get_net_stats(&net);

    return 0;
}

void stats_cleanup(void) {
    // Nothing to clean up - no allocations
}

int get_cpu_stats(cpu_stats_t *stats) {
    if (!stats) return -1;

    mach_msg_type_number_t count = HOST_CPU_LOAD_INFO_COUNT;
    host_cpu_load_info_data_t cpu_load;

    kern_return_t kr = host_statistics(mach_host_self(),
                                        HOST_CPU_LOAD_INFO,
                                        (host_info_t)&cpu_load,
                                        &count);

    if (kr != KERN_SUCCESS) {
        stats->usage_percent = 0.0;
        return -1;
    }

    uint64_t total_ticks = 0;
    for (int i = 0; i < CPU_STATE_MAX; i++) {
        total_ticks += cpu_load.cpu_ticks[i];
    }

    uint64_t idle_ticks = cpu_load.cpu_ticks[CPU_STATE_IDLE];

    uint64_t total_diff = total_ticks - prev_total_ticks;
    uint64_t idle_diff = idle_ticks - prev_idle_ticks;

    if (total_diff > 0) {
        stats->usage_percent = 100.0 * (1.0 - ((double)idle_diff / (double)total_diff));
    } else {
        stats->usage_percent = 0.0;
    }

    prev_total_ticks = total_ticks;
    prev_idle_ticks = idle_ticks;

    return 0;
}

int get_mem_stats(mem_stats_t *stats) {
    if (!stats) return -1;

    // Get total physical memory
    int64_t total_mem = 0;
    size_t len = sizeof(total_mem);
    if (sysctlbyname("hw.memsize", &total_mem, &len, NULL, 0) != 0) {
        return -1;
    }

    // Get VM statistics
    mach_msg_type_number_t count = HOST_VM_INFO64_COUNT;
    vm_statistics64_data_t vm_stats;

    kern_return_t kr = host_statistics64(mach_host_self(),
                                          HOST_VM_INFO64,
                                          (host_info64_t)&vm_stats,
                                          &count);

    if (kr != KERN_SUCCESS) {
        return -1;
    }

    // Get page size
    vm_size_t page_size;
    host_page_size(mach_host_self(), &page_size);

    // Calculate used memory (active + wired + compressed)
    uint64_t used = ((uint64_t)vm_stats.active_count +
                     (uint64_t)vm_stats.wire_count +
                     (uint64_t)vm_stats.compressor_page_count) * page_size;

    stats->total_bytes = (uint64_t)total_mem;
    stats->used_bytes = used;
    stats->total_gb = (double)total_mem / (1024.0 * 1024.0 * 1024.0);
    stats->used_gb = (double)used / (1024.0 * 1024.0 * 1024.0);

    return 0;
}

int get_disk_stats(disk_stats_t *stats) {
    if (!stats) return -1;

    struct statfs sfs;

    // Get stats for root filesystem
    if (statfs("/", &sfs) != 0) {
        return -1;
    }

    uint64_t total = (uint64_t)sfs.f_blocks * sfs.f_bsize;
    uint64_t free = (uint64_t)sfs.f_bavail * sfs.f_bsize;
    uint64_t used = total - free;

    stats->total_bytes = total;
    stats->free_bytes = free;
    stats->used_bytes = used;
    stats->used_gb = (double)used / (1024.0 * 1024.0 * 1024.0);
    stats->free_gb = (double)free / (1024.0 * 1024.0 * 1024.0);

    return 0;
}

int get_net_stats(net_stats_t *stats) {
    if (!stats) return -1;

    struct ifaddrs *ifap, *ifa;

    if (getifaddrs(&ifap) != 0) {
        return -1;
    }

    uint64_t total_in = 0;
    uint64_t total_out = 0;

    for (ifa = ifap; ifa != NULL; ifa = ifa->ifa_next) {
        if (ifa->ifa_addr == NULL) continue;
        if (ifa->ifa_addr->sa_family != AF_LINK) continue;

        // Skip loopback
        if (ifa->ifa_flags & IFF_LOOPBACK) continue;

        struct if_data *if_data = (struct if_data *)ifa->ifa_data;
        if (if_data) {
            total_in += if_data->ifi_ibytes;
            total_out += if_data->ifi_obytes;
        }
    }

    freeifaddrs(ifap);

    time_t now = time(NULL);
    double time_diff = difftime(now, prev_net_time);

    if (time_diff > 0 && prev_net_time > 0) {
        uint64_t bytes_in_diff = total_in - prev_bytes_in;
        uint64_t bytes_out_diff = total_out - prev_bytes_out;

        // Convert to MB/s
        stats->rate_in_mbps = ((double)bytes_in_diff / time_diff) / (1024.0 * 1024.0);
        stats->rate_out_mbps = ((double)bytes_out_diff / time_diff) / (1024.0 * 1024.0);
    } else {
        stats->rate_in_mbps = 0.0;
        stats->rate_out_mbps = 0.0;
    }

    stats->bytes_in = total_in;
    stats->bytes_out = total_out;

    prev_bytes_in = total_in;
    prev_bytes_out = total_out;
    prev_net_time = now;

    return 0;
}
