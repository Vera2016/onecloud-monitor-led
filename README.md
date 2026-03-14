

### 玩客云 监听资源 修改led颜色

<div class="joplin-table-wrapper"><table border="1" style="border-collapse: collapse; width: 100.036%;"><colgroup><col style="width: 49.9196%;"><col style="width: 49.9196%;"></colgroup><thead><tr><th scope="col">系统资源状态</th><th scope="col">led颜色</th></tr><tr><th scope="col">网络未连接</th><th scope="col">黄色闪烁</th></tr><tr><th scope="col">docker未启动</th><th scope="col">白色闪烁</th></tr></thead><tbody><tr><td><h3 id="cpu负载-1~15-绿色">cpu负载 1~1.5</h3></td><td>绿色</td></tr><tr><td><h3 id="cpu负载">cpu负载 <span style="font-size: 15px;">1.5~2.5</span></h3></td><td>黄色</td></tr><tr><td><h3 id="cpu负载-15~25">cpu负载 2.5~3.5</h3></td><td>红色</td></tr><tr><td><h3 id="cpu负载-25~35">cpu负载 3.5~4</h3></td><td>红色闪烁</td></tr></tbody></table></div>

&nbsp;               

1.  编写脚本

```shell
nano /usr/local/bin/onecloud-monitor-led.sh
```

&nbsp;       脚本具体内容

```shell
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

```

2.  给权限

```shell
chmod +x /usr/local/bin/onecloud-monitor-led.sh
```

3.  测试

```shell
sudo /usr/local/bin/onecloud-monitor-led.sh
```

4.  开机启动脚本

```shell
nano /etc/rc.local 
添加如下到 exit 0 前
/usr/local/bin/onecloud-monitor-led.sh &
```

5.  重启、判断是否生效

```shell
ps -ef | grep monitor_led.sh | grep -v grep

```

&nbsp;