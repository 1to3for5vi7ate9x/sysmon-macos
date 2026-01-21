#import <Cocoa/Cocoa.h>
#include "stats.h"

#define BAR_WIDTH 30.0
#define BAR_HEIGHT 10.0
#define BAR_SPACING 2.0
#define SECTION_SPACING 8.0

// Custom view for drawing colored bars
@interface StatsView : NSView
@property (nonatomic) double cpuPercent;
@property (nonatomic) double ramPercent;
@property (nonatomic) double ramGb;
@property (nonatomic) double ssdPercent;
@property (nonatomic) double ssdUsedGb;
@property (nonatomic) double netIn;
@property (nonatomic) double netOut;
@end

@implementation StatsView

- (NSColor *)colorForPercent:(double)percent {
    if (percent < 50.0) {
        return [NSColor colorWithRed:0.2 green:0.8 blue:0.2 alpha:1.0]; // Green
    } else if (percent < 80.0) {
        return [NSColor colorWithRed:1.0 green:0.6 blue:0.0 alpha:1.0]; // Orange
    } else {
        return [NSColor colorWithRed:0.9 green:0.2 blue:0.2 alpha:1.0]; // Red
    }
}

- (void)drawBarWithLabel:(NSString *)label
                 percent:(double)percent
             displayText:(NSString *)displayText
                       x:(CGFloat)x
                       y:(CGFloat)y {
    // Draw label
    NSDictionary *labelAttrs = @{
        NSFontAttributeName: [NSFont monospacedSystemFontOfSize:9 weight:NSFontWeightMedium],
        NSForegroundColorAttributeName: [NSColor labelColor]
    };
    [label drawAtPoint:NSMakePoint(x, y) withAttributes:labelAttrs];

    CGFloat labelWidth = [label sizeWithAttributes:labelAttrs].width + 3;
    CGFloat barX = x + labelWidth;

    // Background bar (dark gray)
    NSRect bgRect = NSMakeRect(barX, y, BAR_WIDTH, BAR_HEIGHT);
    [[NSColor colorWithWhite:0.3 alpha:0.5] setFill];
    [[NSBezierPath bezierPathWithRoundedRect:bgRect xRadius:2 yRadius:2] fill];

    // Foreground bar (colored based on percent)
    if (percent > 0) {
        CGFloat fillWidth = (BAR_WIDTH * percent) / 100.0;
        if (fillWidth > BAR_WIDTH) fillWidth = BAR_WIDTH;
        NSRect fillRect = NSMakeRect(barX, y, fillWidth, BAR_HEIGHT);
        [[self colorForPercent:percent] setFill];
        [[NSBezierPath bezierPathWithRoundedRect:fillRect xRadius:2 yRadius:2] fill];
    }

    // Draw text inside the bar (centered) with shadow for visibility
    NSShadow *shadow = [[NSShadow alloc] init];
    shadow.shadowColor = [NSColor colorWithWhite:0.0 alpha:0.7];
    shadow.shadowOffset = NSMakeSize(0, -1);
    shadow.shadowBlurRadius = 2.0;

    NSDictionary *textAttrs = @{
        NSFontAttributeName: [NSFont monospacedSystemFontOfSize:8 weight:NSFontWeightBold],
        NSForegroundColorAttributeName: [NSColor whiteColor],
        NSShadowAttributeName: shadow
    };
    NSSize textSize = [displayText sizeWithAttributes:textAttrs];
    CGFloat textX = barX + (BAR_WIDTH - textSize.width) / 2.0;
    CGFloat textY = y + (BAR_HEIGHT - textSize.height) / 2.0;
    [displayText drawAtPoint:NSMakePoint(textX, textY) withAttributes:textAttrs];
}

- (NSString *)formatNetRate:(double)mbps {
    if (mbps < 0.01) {
        return @"0K";
    } else if (mbps < 1.0) {
        return [NSString stringWithFormat:@"%.0fK", mbps * 1024.0];
    } else {
        return [NSString stringWithFormat:@"%.1fM", mbps];
    }
}

- (void)drawRect:(NSRect)dirtyRect {
    [super drawRect:dirtyRect];

    CGFloat x = 4.0;
    CGFloat y = (self.bounds.size.height - BAR_HEIGHT) / 2.0;

    // CPU bar - show percentage
    NSString *cpuText = [NSString stringWithFormat:@"%.0f%%", self.cpuPercent];
    [self drawBarWithLabel:@"C" percent:self.cpuPercent displayText:cpuText x:x y:y];
    x += 12 + BAR_WIDTH + SECTION_SPACING;

    // RAM bar - show GB value
    NSString *ramText = [NSString stringWithFormat:@"%.0fG", self.ramGb];
    [self drawBarWithLabel:@"R" percent:self.ramPercent displayText:ramText x:x y:y];
    x += 12 + BAR_WIDTH + SECTION_SPACING;

    // SSD bar - show GB used
    NSString *ssdText = [NSString stringWithFormat:@"%.0fG", self.ssdUsedGb];
    [self drawBarWithLabel:@"S" percent:self.ssdPercent displayText:ssdText x:x y:y];
    x += 12 + BAR_WIDTH + SECTION_SPACING;

    // Network text
    NSDictionary *netAttrs = @{
        NSFontAttributeName: [NSFont monospacedSystemFontOfSize:9 weight:NSFontWeightRegular],
        NSForegroundColorAttributeName: [NSColor labelColor]
    };

    NSString *netStr = [NSString stringWithFormat:@"↓%@ ↑%@",
                        [self formatNetRate:self.netIn],
                        [self formatNetRate:self.netOut]];
    [netStr drawAtPoint:NSMakePoint(x, y) withAttributes:netAttrs];
}

@end

@interface AppDelegate : NSObject <NSApplicationDelegate>
@property (strong, nonatomic) NSStatusItem *statusItem;
@property (strong, nonatomic) NSTimer *updateTimer;
@property (strong, nonatomic) StatsView *statsView;
@end

@implementation AppDelegate

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    stats_init();

    // Calculate view width
    CGFloat viewWidth = 4.0 + (12 + BAR_WIDTH + SECTION_SPACING) * 3 + 70;

    self.statusItem = [[NSStatusBar systemStatusBar] statusItemWithLength:viewWidth];

    // Create custom view
    self.statsView = [[StatsView alloc] initWithFrame:NSMakeRect(0, 0, viewWidth, 22)];
    self.statusItem.button.subviews = @[self.statsView];

    // Create menu
    NSMenu *menu = [[NSMenu alloc] init];
    [menu addItemWithTitle:@"Quit" action:@selector(terminate:) keyEquivalent:@"q"];
    self.statusItem.menu = menu;

    [self updateStats];

    self.updateTimer = [NSTimer scheduledTimerWithTimeInterval:2.0
                                                        target:self
                                                      selector:@selector(updateStats)
                                                      userInfo:nil
                                                       repeats:YES];
    [[NSRunLoop currentRunLoop] addTimer:self.updateTimer forMode:NSRunLoopCommonModes];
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

    double ramPercent = (mem.used_gb / mem.total_gb) * 100.0;
    double ssdPercent = ((double)disk.used_bytes / (double)disk.total_bytes) * 100.0;

    self.statsView.cpuPercent = cpu.usage_percent;
    self.statsView.ramPercent = ramPercent;
    self.statsView.ramGb = mem.used_gb;
    self.statsView.ssdPercent = ssdPercent;
    self.statsView.ssdUsedGb = disk.used_gb;
    self.statsView.netIn = net.rate_in_mbps;
    self.statsView.netOut = net.rate_out_mbps;

    [self.statsView setNeedsDisplay:YES];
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
