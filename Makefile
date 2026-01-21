CC = clang
CFLAGS = -Wall -Wextra -O2
OBJCFLAGS = -fobjc-arc
FRAMEWORKS = -framework Cocoa -framework IOKit

TARGET = sysmon-macos
SRCS_C = stats.c
SRCS_M = main.m
OBJS = stats.o main.o

.PHONY: all clean run

all: $(TARGET)

$(TARGET): $(OBJS)
	$(CC) $(CFLAGS) -o $@ $^ $(FRAMEWORKS)

stats.o: stats.c stats.h
	$(CC) $(CFLAGS) -c $< -o $@

main.o: main.m stats.h
	$(CC) $(CFLAGS) $(OBJCFLAGS) -c $< -o $@

clean:
	rm -f $(OBJS) $(TARGET)

run: $(TARGET)
	./$(TARGET)
