#!/bin/bash

# LED 路径 (请确保路径与你的系统一致)
RED="/sys/class/leds/onecloud:red:alive"
GREEN="/sys/class/leds/onecloud:green:alive"
BLUE="/sys/class/leds/onecloud:blue:alive"

# 初始化：关闭所有灯并重置触发器
reset_leds() {
    for l in "$RED" "$GREEN" "$BLUE"; do
        echo none > "$l/trigger" 2>/dev/null
        echo 0 > "$l/brightness" 2>/dev/null
    done
}

while true; do
    # 1. 优先级最高：网络检测 (Ping 百度)
    if ! ping -c 1 -W 1 223.5.5.5 > /dev/null 2>&1; then
        reset_leds
        # 断网：黄色闪烁 (红+绿)
        echo timer > "$RED/trigger"
        echo timer > "$GREEN/trigger"
        echo 1 > "$RED/brightness"
        echo 1 > "$GREEN/brightness"

    # 2. 优先级次之：Docker 服务检测
    elif ! systemctl is-active --quiet docker; then
        reset_leds
        # Docker 异常：白色闪烁 (红+绿+蓝)
        echo timer > "$RED/trigger"
        echo timer > "$GREEN/trigger"
        echo timer > "$BLUE/trigger"
        echo 1 > "$RED/brightness"
        echo 1 > "$GREEN/brightness"
        echo 1 > "$BLUE/brightness"

    # 3. 正常逻辑：CPU 负载检测
    else
        # 获取 1 分钟平均负载 (保留一位小数用于精确判断)
        load_full=$(awk '{print $1}' /proc/loadavg)
        
        # 使用 bc 进行浮点数比较
        if [ $(echo "$load_full < 1.5" | bc) -eq 1 ]; then
            # < 1.5: 绿色常亮
            reset_leds
            echo 1 > "$GREEN/brightness"
        elif [ $(echo "$load_full < 2.5" | bc) -eq 1 ]; then
            # 1 到 2.5 之间 (不含3): 黄色常亮 (红+绿)
            reset_leds
            echo 1 > "$RED/brightness"
            echo 1 > "$GREEN/brightness"
        elif [ $(echo "$load_full < 3.5" | bc) -eq 1 ]; then
            # 2 到 3.5 之间 (不含4): 红色常亮
            reset_leds
            echo 1 > "$RED/brightness"
        else
            # >= 3.5: 红色慢闪 (使用内核 timer)
            reset_leds
            echo timer > "$RED/trigger"
            echo 1 > "$RED/brightness"
            # 设定闪烁频率：亮 800ms，灭 800ms
            echo 800 > "$RED/delay_on"
            echo 800 > "$RED/delay_off"
        fi
    fi

    sleep 5 # 每 5 秒检测一次
done
