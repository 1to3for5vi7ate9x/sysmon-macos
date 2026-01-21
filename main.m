#import <Cocoa/Cocoa.h>
#include "stats.h"

@interface AppDelegate : NSObject <NSApplicationDelegate>
@property (strong, nonatomic) NSStatusItem *statusItem;
@property (strong, nonatomic) NSTimer *updateTimer;
@end

@implementation AppDelegate

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    // Initialize stats module
    stats_init();

    // Create status bar item with variable length
    self.statusItem = [[NSStatusBar systemStatusBar] statusItemWithLength:NSVariableStatusItemLength];

    // Configure the button
    if (self.statusItem.button) {
        self.statusItem.button.font = [NSFont monospacedSystemFontOfSize:11 weight:NSFontWeightRegular];
    }

    // Create menu for right-click
    NSMenu *menu = [[NSMenu alloc] init];
    [menu addItemWithTitle:@"Quit" action:@selector(terminate:) keyEquivalent:@"q"];
    self.statusItem.menu = menu;

    // Initial update
    [self updateStats];

    // Update every 2 seconds
    self.updateTimer = [NSTimer scheduledTimerWithTimeInterval:2.0
                                                        target:self
                                                      selector:@selector(updateStats)
                                                      userInfo:nil
                                                       repeats:YES];
    // Ensure timer fires even during menu tracking
    [[NSRunLoop currentRunLoop] addTimer:self.updateTimer forMode:NSRunLoopCommonModes];
}

- (NSString *)formatNetRate:(double)mbps {
    if (mbps < 0.01) {
        return @"0 KB/s";
    } else if (mbps < 1.0) {
        return [NSString stringWithFormat:@"%.0f KB/s", mbps * 1024.0];
    } else {
        return [NSString stringWithFormat:@"%.1f MB/s", mbps];
    }
}

- (void)updateStats {
    cpu_stats_t cpu;
    mem_stats_t mem;
    disk_stats_t disk;
    net_stats_t net;

    get_cpu_stats(&cpu);
    get_mem_stats(&mem);
    get_disk_stats(&disk);
    get_net_stats(&net);

    NSString *netIn = [self formatNetRate:net.rate_in_mbps];
    NSString *netOut = [self formatNetRate:net.rate_out_mbps];

    NSString *statsString = [NSString stringWithFormat:@"CPU %.0f%% | RAM %.1fG | SSD %.0fG | ↓%@ ↑%@",
                             cpu.usage_percent,
                             mem.used_gb,
                             disk.used_gb,
                             netIn,
                             netOut];

    if (self.statusItem.button) {
        self.statusItem.button.title = statsString;
    }
}

- (void)applicationWillTerminate:(NSNotification *)notification {
    [self.updateTimer invalidate];
    stats_cleanup();
}

@end

int main(int argc __unused, const char *argv[] __unused) {
    @autoreleasepool {
        NSApplication *app = [NSApplication sharedApplication];
        [app setActivationPolicy:NSApplicationActivationPolicyAccessory];

        AppDelegate *delegate = [[AppDelegate alloc] init];
        app.delegate = delegate;

        [app run];
    }
    return 0;
}
